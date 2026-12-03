#!/usr/bin/env bash
# Run every harness test: bash scripts/agent-harness/run-tests.sh
cd "$(dirname "$0")/test" || exit 1
status=0
for t in test-*.sh; do
  out=$(bash "$t"); code=$?
  printf '%-26s %s/%s passed\n' "$t" "$(grep -c '^ok' <<<"$out")" "$(grep -cE '^(ok|FAIL)' <<<"$out")"
  [ $code -ne 0 ] && { grep '^FAIL' -A3 <<<"$out"; status=1; }
done
exit $status
