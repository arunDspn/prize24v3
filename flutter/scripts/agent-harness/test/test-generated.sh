#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
t "Edit a .g.dart" 2 "$(w Edit features/x/lib/a.g.dart 'x' 'y')"
t "Write a .gr.dart" 2 "$(w Write apps/a/lib/router.gr.dart 'x')"
t "Write an injector.module.dart" 2 "$(w Write features/x/lib/src/di/injector.module.dart 'x')"
t "Edit .archipelago/base" 2 "$(w Edit .archipelago/base/auth/lib/a.dart 'x' 'y')"
t "Edit .archipelago/generated" 2 "$(w Edit .archipelago/generated/auth.json 'x' 'y')"
t "marker in the new text" 0 "$(w Write features/x/lib/a.g.dart '// generated-ok: patching a generator bug until upstream fixes it')"
t "ordinary dart file passes" 0 "$(w Write features/x/lib/a.dart 'x')"
# source() decides which files the content rules police; .archipelago/base is skipped at any depth.
src() { (cd "$root/scripts/agent-harness" && python3 -c 'import rules,sys; print(rules.source(sys.argv[1]))' "$1"); }
check() { got=$(src "$2"); if [ "$got" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1 (got $got, want $3)"; fail=1; fi; }
check "root .archipelago/base is skipped" .archipelago/base/auth/lib/a.dart False
check "nested app/.archipelago/base is skipped" app/.archipelago/base/auth/lib/a.dart False
check "deeply nested .archipelago/base is skipped" a/b/.archipelago/base/x/lib/a.dart False
check "a dir merely named like it is kept" app/not.archipelago/x/lib/a.dart True
check "ordinary source is kept" features/x/lib/a.dart True
exit $fail
