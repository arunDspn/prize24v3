#!/usr/bin/env bash
# rules_local.py extends the shipped rules; a broken one never blocks a commit.
. "$(dirname "$0")/lib.sh"
mkdir "$tmp/h" && cp "$root/scripts/agent-harness/harness.py" "$root/scripts/agent-harness/rules.py" "$tmp/h/"
hook="$tmp/h/harness.py"
t "nothing local: a TODO line passes" 0 "$(w Write features/x/lib/a.dart '// TODO(x) later')"
cat > "$tmp/h/rules_local.py" <<'PY'
import re
FILE_RULES = [{"name": "todo", "pattern": re.compile(r"TODO"), "scope": lambda rel: rel.endswith(".dart"),
               "skip_comments": False, "message": "no TODO in code."}]
PY
t "local rule blocks" 2 "$(w Write features/x/lib/a.dart '// TODO(x) later')"
t "local rule marker" 0 "$(w Write features/x/lib/a.dart '// TODO(x) later todo-ok: tracked in the backlog')"
t "shipped rules still apply" 2 "$(w Write features/x/lib/a.dart 'final c = Theme.of(context);')"
printf 'def broken(:\n' > "$tmp/h/rules_local.py"
t "a broken rules_local.py does not block" 0 "$(w Write features/x/lib/a.dart 'final a = 1;')"
exit $fail
