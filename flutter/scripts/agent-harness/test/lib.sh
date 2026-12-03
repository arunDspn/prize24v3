# Sourced by test-*.sh. Builds a throwaway git repo inside the checkout (not /tmp)
# as CLAUDE_PROJECT_DIR and feeds hook JSON to harness.py.
set -u
root=$(cd "$(dirname "$0")/../../.." && pwd)
hook="$root/scripts/agent-harness/harness.py"
tmp=$(mktemp -d "$root/.harness-test.XXXXXX"); trap 'rm -rf "$tmp"' EXIT
export CLAUDE_PROJECT_DIR="$tmp"
fail=0
git -C "$tmp" init -q

# t <name> <expected exit> <json>
t() { printf '%s' "$3" | python3 "$hook" >"$tmp/.out" 2>&1; got=$?
  if [ "$got" = "$2" ]; then echo "ok   $1"; else echo "FAIL $1 (got $got, want $2)"; sed 's/^/     /' "$tmp/.out"; fail=1; fi; }
# w <tool> <path relative to the repo> <content|new_string> [old_string]
w() { python3 -c 'import json,sys; t,p,n,o=sys.argv[1:5]; print(json.dumps({"tool_name":t,"cwd":sys.argv[5],"tool_input":{"file_path":p if p.startswith("/") else sys.argv[5]+"/"+p,"content":n,"new_string":n,"old_string":o}}))' "$1" "$2" "$3" "${4:-}" "$tmp"; }
# c <bash command>
c() { python3 -c 'import json,sys; print(json.dumps({"tool_name":"Bash","cwd":sys.argv[2],"tool_input":{"command":sys.argv[1]}}))' "$1" "$tmp"; }
# put <path> <content>: write a file in the test repo
put() { mkdir -p "$(dirname "$tmp/$1")"; printf '%s' "$2" > "$tmp/$1"; }
base() { git -C "$tmp" add -A && git -C "$tmp" -c user.email=a@b -c user.name=t commit -qm base; }
