#!/usr/bin/env bash
# The git-hook and CI modes, through real commits with .githooks active.
. "$(dirname "$0")/lib.sh"
mkdir -p "$tmp/scripts/agent-harness" "$tmp/.hooks"
cp "$root/.githooks/pre-commit" "$root/.githooks/commit-msg" "$tmp/.hooks/"
ln -s "$root/scripts/agent-harness/harness.py" "$tmp/scripts/agent-harness/harness.py"
f=features/x/lib/p.dart
put features/y/lib/old.dart $'final a = GetIt.asNewInstance();\n'
git -C "$tmp" config core.hooksPath .hooks
git -C "$tmp" -c user.email=a@b -c user.name=t add -A
git -C "$tmp" -c user.email=a@b -c user.name=t commit -qm "feat: generated baseline" >/dev/null 2>&1
if [ $? = 0 ]; then echo "ok   the first commit (generated baseline) is not checked"; else echo "FAIL first commit blocked"; fail=1; fi
put $f $'final a = 1;\n'; base
git -C "$tmp" config core.hooksPath .hooks
gc() { git -C "$tmp" -c user.email=a@b -c user.name=t commit -q "$@" >/dev/null 2>&1; }
r() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1 (got $3, want $2)"; fail=1; fi; }
put $f $'final a = 1;\nfinal b = GetIt.asNewInstance();\n'
gc -m "feat: x" -- $f; r "pre-commit blocks git commit -- <path>" 1 $?
gc -am "feat: x"; r "pre-commit blocks git commit -am" 1 $?
put $f $'final a = 1;\nfinal b = context.colors;\n'
gc -am "Update"; r "commit-msg blocks a non-conventional subject" 1 $?
gc -am "feat: use context.colors"; r "clean commit passes" 0 $?
put $f $'final a = 1;\nfinal b = context.colors;\nfinal c = GetIt.asNewInstance();\n'
gc -am "feat: y" --no-verify; r "--no-verify bypass (CI catches it)" 0 $?
(cd "$tmp" && python3 "$hook" --range HEAD~1..HEAD >/dev/null 2>&1); r "--range flags the bypassed commit" 1 $?
(cd "$tmp" && python3 "$hook" --range HEAD~2..HEAD~1 >/dev/null 2>&1); r "--range passes a clean range" 0 $?
put $f $'final a = 1;\nfinal b = context.colors;\nfinal c = Theme.of(context);\n'
gc -am "feat: z"; r "a warn-on-commit rule (Theme.of) does not block a commit" 0 $?
exit $fail
