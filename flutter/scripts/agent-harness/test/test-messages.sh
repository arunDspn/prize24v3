#!/usr/bin/env bash
. "$(dirname "$0")/lib.sh"
put a.txt x; base
t "free-form subject" 2 "$(c 'git commit -m "Update stuff"')"
t "unknown type" 2 "$(c 'git commit -m "ops(web): rotate keys"')"
t "feat(scope)" 0 "$(c 'git commit -m "feat(auth): add login"')"
t "Co-Authored-By Claude" 2 "$(c "git commit -m \"\$(cat <<'EOF2'
feat: x

Co-Authored-By: Claude <noreply@anthropic.com>
EOF2
)\"")"
t "no -m (checked by commit-msg)" 0 "$(c 'git commit')"
exit $fail
