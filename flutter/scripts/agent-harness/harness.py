#!/usr/bin/env python3
"""Claude Code PreToolUse hook: block changes that break an agreed convention.

Runs on Write|Edit|MultiEdit (the lines the edit adds) and on Bash (command
rules, plus the lines a `git commit` would add). Only added lines are checked,
so existing code never trips a rule. A commit is read from the index, and from
the working tree for whatever the same command commits without staging first:
`git commit -- <paths>`, `git commit <paths>`, `git commit -a/-am`, and paths
a preceding `git add` in the same command stages.

The same rules run from git hooks and CI: `harness.py --staged` (pre-commit,
sees exactly what git commits), `--msg <file>` (commit-msg), `--range a..b`.

Exemption: `<rule>-ok: <reason>` on the line or the line above (any comment
syntax), or `# <rule>-ok: <reason>` anywhere in a Bash command. Rules live in
rules.py (project rules: rules_local.py); tests in test/.
"""
import json
import os
import re
import shlex
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.realpath(__file__)))
import rules  # noqa: E402

# A generated project adds its own rules in rules_local.py (never overwritten by a brick).
try:
    import rules_local  # noqa: E402
except ModuleNotFoundError as e:
    if e.name != "rules_local":
        sys.stderr.write(f"agent-harness: rules_local.py not loaded: {e}\n")
except Exception as e:  # a broken local rule file must not block every commit
    sys.stderr.write(f"agent-harness: rules_local.py not loaded: {e}\n")
else:
    for _kind in ("FILE_RULES", "PATH_RULES", "COMMAND_RULES", "MESSAGE_RULES"):
        getattr(rules, _kind).extend(getattr(rules_local, _kind, []))

COMMENT = re.compile(r"^\s*(//|#|\*|/\*|<!--)")


def ok(rule, *lines):
    marker = re.compile(r"\b" + re.escape(rule) + r"-ok:\s*\S")
    return any(marker.search(line or "") for line in lines)


def repo_root(path):
    d = os.path.dirname(os.path.abspath(path))
    while d != "/":
        if os.path.exists(os.path.join(d, ".git")):
            return d
        d = os.path.dirname(d)
    return None


def inside(path, project):
    try:
        return os.path.commonpath([os.path.realpath(path), os.path.realpath(project)]) == os.path.realpath(project)
    except ValueError:
        return False


def read(path):
    try:
        with open(path, encoding="utf-8") as f:
            return f.read()
    except (OSError, UnicodeDecodeError):
        return ""


def git(root, *args):
    # Fixed output shape: a user's diff.noprefix, mnemonicPrefix or color settings must not blind the parser.
    extra = ["--no-ext-diff", "--no-color", "--src-prefix=a/", "--dst-prefix=b/"] if args[:1] == ("diff",) else []
    cmd = ["git", "-C", root, "-c", "core.quotePath=false", "-c", "color.ui=never", args[0], *extra, *args[1:]]
    return subprocess.run(cmd, capture_output=True, text=True, errors="replace").stdout


WARNINGS = []


def has_commits(root):
    """False only for a repository with no commit on any ref (the generated baseline)."""
    return bool(git(root, "rev-list", "-n1", "--all").strip())


def check_lines(rel, added, commit=False):
    """added: [(line, previous line)] -> ["rule: rel: line"]. At commit time a rule marked
    warn_on_commit only warns: code a later brick generates may break it, and the user did not write it."""
    hits = []
    for rule in rules.FILE_RULES:
        if not rule["scope"](rel):
            continue
        skip = rule.get("skip_comments", True)
        skip = skip(rel) if callable(skip) else skip
        for line, prev in added:
            if skip and COMMENT.match(line):
                continue
            if rule["pattern"].search(line) and not ok(rule["name"], line, prev):
                (WARNINGS if commit and rule.get("warn_on_commit") else hits).append((rule, f"{rel}: {line.strip()[:160]}"))
    return hits


def edit_added(tool, ti, current):
    if tool == "Write":
        edits = [(current, ti.get("content", ""))]
    elif tool == "Edit":
        edits = [(ti.get("old_string", ""), ti.get("new_string", ""))]
    else:
        edits = [(e.get("old_string", ""), e.get("new_string", "")) for e in ti.get("edits", [])]
    added = []
    for old, new in edits:
        old_set = {l.strip() for l in old.splitlines()}
        before = ""
        if tool != "Write" and old and old in current:
            pre = current[: current.index(old)].splitlines()
            before = pre[-1] if pre else ""
        lines = new.splitlines()
        for i, line in enumerate(lines):
            if line.strip() and line.strip() not in old_set:
                added.append((line, lines[i - 1] if i else before))
    return added


HEREDOC_BODY = re.compile(r"(<<-?\s*(['\"]?)(\w+)\2[^\n]*\n).*?\n[ \t]*\3[ \t]*(?=\n|$)", re.S)


def segments(cmd):
    if "$(cat <<" not in cmd:  # a commit message heredoc is read by the commit rules
        cmd = HEREDOC_BODY.sub(r"\1", cmd)
    lex = shlex.shlex(cmd, posix=True, punctuation_chars="();<>|&\n")
    lex.whitespace = " \t\r"
    lex.whitespace_split = True
    lex.commenters = ""
    out, cur = [], []
    for tok in lex:
        if set(tok) <= set("()"):
            continue
        if set(tok) <= set("&|;\n"):
            out.append(cur)
            cur = []
        else:
            cur.append(tok)
    out.append(cur)
    return [s for s in out if s]


def program(seg):
    """Drop leading VAR=x assignments and `git -C dir` / `git -c k=v`; return the remaining tokens."""
    i = 0
    while i < len(seg) and re.match(r"^[A-Za-z_]\w*=", seg[i]):
        i += 1
    seg = seg[i:]
    if seg[:1] == ["git"]:
        j = 1
        while j + 1 < len(seg) and seg[j] in ("-C", "-c"):
            j += 2
        seg = ["git"] + seg[j:]
    return seg


VALUE_OPTS = {"-m", "-F", "-c", "-C", "-t", "--message", "--file", "--author", "--date",
              "--cleanup", "--fixup", "--squash", "--trailer", "--template", "--reuse-message",
              "--reedit-message", "--pathspec-from-file"}


HEREDOC = re.compile(r"^\$\(cat <<-?['\"]?(\w+)['\"]?\n(.*?)\n\s*\1\s*\)$", re.S)


def parse_commit(args):
    """-> (all_tracked, pathspecs, message_files, messages)"""
    all_tracked, paths, files, msgs = False, [], [], []
    i = 0
    while i < len(args):
        a = args[i]
        if a == "--":
            paths += args[i + 1:]
            break
        if a in ("-a", "--all"):
            all_tracked = True
        elif a in ("-F", "--file"):
            files.append(args[i + 1] if i + 1 < len(args) else "")
            i += 1
        elif a in ("-m", "--message"):
            msgs.append(args[i + 1] if i + 1 < len(args) else "")
            i += 1
        elif a in VALUE_OPTS:
            i += 1
        elif a.startswith("--"):
            if a.startswith("--file="):
                files.append(a.split("=", 1)[1])
            elif a.startswith("--message="):
                msgs.append(a.split("=", 1)[1])
        elif a.startswith(("-u", "-S")):
            pass
        elif a.startswith("-") and len(a) > 1:
            for j, ch in enumerate(a[1:]):
                if ch == "a":
                    all_tracked = True
                if ch in "mFcCt":
                    value = a[j + 2:] or (args[i + 1] if i + 1 < len(args) else "")
                    if ch == "F":
                        files.append(value)
                    if ch == "m":
                        msgs.append(value)
                    if j + 2 == len(a):
                        i += 1
                    break
        else:
            paths.append(a)
        i += 1
    msgs = [HEREDOC.sub(r"\2", m) for m in msgs]
    return all_tracked, paths, files, msgs


def check_message(text, where):
    return [(rule, where) for rule in rules.MESSAGE_RULES if rule["check"](text)]


def diff_added(root, diff, source):
    """Parse `git diff -U0` -> {rel: [(line, prev)]}; source(rel) gives the post-change text."""
    numbers, cur = {}, None
    for l in diff.splitlines():
        if l.startswith("+++ "):
            cur = l[6:] if l.startswith("+++ b/") else None
            if cur:
                numbers.setdefault(cur, [])
        elif l.startswith("@@") and cur:
            m = re.search(r"\+(\d+)(?:,(\d+))?", l)
            s, n = int(m.group(1)), int(m.group(2) or 1)
            numbers[cur].extend(range(s, s + n))
    out = {}
    for rel, ns in numbers.items():
        lines = source(rel).splitlines()
        out[rel] = [(lines[n - 1], lines[n - 2] if n > 1 else "") for n in ns if 0 < n <= len(lines)]
    return out


def commit_added(root, all_tracked, paths):
    """Lines the commit adds -> {rel: [(line, prev)]}."""
    worktree = lambda rel: read(os.path.join(root, rel))
    index = lambda rel: git(root, "show", ":" + rel)
    out = {}
    if not paths:
        out.update(diff_added(root, git(root, "diff", "--cached", "-U0"), index))
    if all_tracked or paths:
        out.update(diff_added(root, git(root, "diff", "HEAD", "-U0", "--", *paths), worktree))
    if paths:
        for rel in git(root, "ls-files", "--others", "--exclude-standard", "--", *paths).splitlines():
            lines = worktree(rel).splitlines()
            out[rel] = [(l, lines[i - 1] if i else "") for i, l in enumerate(lines)]
    return out


def check_bash(cmd, cwd, project):
    hits = []
    try:
        segs = segments(cmd)
    except ValueError:
        segs = []  # unparsable: only the plain-text rules run
    for rule in rules.COMMAND_RULES:
        if rule.get("marker", True) and ok(rule["name"], cmd):
            continue
        reason = rule["check"](cmd, segs, cwd, project)
        if reason:
            hits.append((rule, reason))

    # Lines a commit adds, with the staging the same command does first.
    here, staged_paths, stage_all = cwd, [], False
    for seg in segs:
        seg = program(seg)
        if seg[:1] == ["cd"] and len(seg) > 1:
            here = os.path.normpath(os.path.join(here, os.path.expanduser(seg[1])))
        elif seg[:2] == ["git", "add"]:
            args = [a for a in seg[2:] if not a.startswith("-") or a == "-A"]
            if "-A" in args or "--all" in seg or "." in args:
                stage_all = True
            staged_paths += [os.path.join(here, a) for a in args if a not in ("-A", ".")]
        elif seg[:2] == ["git", "commit"]:
            root = repo_root(os.path.join(here, "x"))
            if not root:
                continue
            all_tracked, paths, msg_files, msgs = parse_commit(seg[2:])
            msgs = [m for m in msgs if "$" not in m]  # not expanded yet; commit-msg checks the real text
            if msgs:
                hits += check_message("\n\n".join(msgs), "commit message: " + msgs[0].splitlines()[0][:100])
            for f in msg_files:
                if f and f != "-":
                    hits += check_message(read(os.path.join(here, f)), f"commit message file {f}")
            if not inside(root, project) or not has_commits(root):
                continue  # outside the project, or the generated baseline commit
            abs_paths = [os.path.join(here, p) for p in paths]
            extra = {}
            if not abs_paths and (staged_paths or stage_all):
                rels = ["."] if stage_all else [os.path.relpath(p, root) for p in staged_paths]
                extra = commit_added(root, False, rels)
            added = commit_added(root, all_tracked, [os.path.relpath(p, root) for p in abs_paths])
            added.update(extra)
            for rel, lines in added.items():
                hits += check_lines(rel, lines, commit=True)
    return hits


def git_mode(args):
    """Git hooks and CI: --staged (pre-commit), --msg <file> (commit-msg), --range <a..b>."""
    root = git(os.getcwd(), "rev-parse", "--show-toplevel").strip()
    hits = []
    # A merge commit carries every incoming line; those were checked on their own branch.
    if args[0] == "--staged" and git(root, "rev-parse", "-q", "--verify", "MERGE_HEAD").strip():
        return hits
    # The first commit of a repository is the generated baseline, not new work.
    if args[0] == "--staged" and not has_commits(root):
        return hits
    if args[0] == "--msg":
        text = "\n".join(l for l in read(args[1]).splitlines() if not l.startswith("#"))
        return check_message(text, "commit message")
    if args[0] == "--staged":
        added = diff_added(root, git(root, "diff", "--cached", "-U0"), lambda rel: git(root, "show", ":" + rel))
    else:
        tip = re.split(r"\.{2,3}", args[1])[-1] or "HEAD"
        added = diff_added(root, git(root, "diff", "-U0", args[1]), lambda rel: git(root, "show", f"{tip}:{rel}"))
    for rel, lines in added.items():
        hits += check_lines(rel, lines, commit=True)
    return hits


def main():
    if len(sys.argv) > 1:
        try:
            return report(git_mode(sys.argv[1:]), 1)
        except Exception as e:  # a harness bug must not block every commit
            sys.stderr.write(f"agent-harness: internal error, check skipped: {e}\n")
            return 0
    data = json.load(sys.stdin)
    tool, ti = data.get("tool_name", ""), data.get("tool_input", {})
    project = os.environ.get("CLAUDE_PROJECT_DIR") or data.get("cwd") or os.getcwd()
    hits = []
    if tool in ("Write", "Edit", "MultiEdit"):
        path = os.path.abspath(ti.get("file_path", ""))
        for rule in rules.PATH_RULES:
            if rule["check"](path) and not ok(rule["name"], ti.get("content", ""), ti.get("new_string", ""), *[e.get("new_string", "") for e in ti.get("edits", [])]):
                hits.append((rule, path))
        root = repo_root(path)
        if root and inside(root, project):
            rel = os.path.relpath(path, root)
            hits += check_lines(rel, edit_added(tool, ti, read(path)))
    elif tool == "Bash":
        hits += check_bash(ti.get("command", ""), data.get("cwd") or project, project)
    return report(hits, 2)


def report(hits, code):
    seen_warn = set()
    for rule, where in WARNINGS:
        if rule["name"] not in seen_warn:
            seen_warn.add(rule["name"])
            sys.stderr.write(f"Warning [{rule['name']}]: {rule['message']}\n")
        sys.stderr.write(f"  {where}\n")
    if not hits:
        return 0
    seen = []
    for rule, where in hits:
        if rule["name"] not in seen:
            seen.append(rule["name"])
            where_marker = "anywhere in the command" if rule in rules.COMMAND_RULES else "on the line or the line above"
            marker = f" Genuine exception: `{rule['name']}-ok: <reason>` {where_marker}." \
                if rule.get("marker", True) and rule not in rules.MESSAGE_RULES else ""
            sys.stderr.write(f"Blocked [{rule['name']}]: {rule['message']}{marker}\n")
        sys.stderr.write(f"  {where}\n")
    return code


if __name__ == "__main__":
    sys.exit(main())
