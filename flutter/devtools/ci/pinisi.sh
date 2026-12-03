#!/usr/bin/env bash
# CI steps for on-demand islands (Pinisi). Every step does nothing in an app
# that declares no `deferred-components`, so one workflow serves both.
#   pinisi.sh enabled        exit 0 when an app declares deferred components
#   pinisi.sh check          `pinisi sync --check`; on a mismatch, says how to
#                            fix it. Needs no build.
#   pinisi.sh sizes <aab>    compressed size of the base and of each module,
#                            to stdout and $GITHUB_STEP_SUMMARY. Fails when the
#                            base is over AAB_BASE_BUDGET (for example 30MB) or
#                            the `aab_base_budget:` key of size_guard.yaml.
set -euo pipefail
cd "$(dirname "$0")/../.."

enabled() { grep -qsE '^[[:space:]]+deferred-components:' apps/*/pubspec.yaml; }

# 30MB, 30M, 512KB, 2G or a plain byte count. Anything else is an error: a
# budget read as a smaller number would fail a good build, or none at all.
to_bytes() {
  awk -v v="$1" 'BEGIN {
    if (match(v, /^[0-9]+(\.[0-9]+)?/) == 0) exit 1
    n = substr(v, 1, RLENGTH); unit = toupper(substr(v, RLENGTH + 1)); gsub(/ /, "", unit)
    if (unit == "" || unit == "B") m = 1
    else if (unit == "K" || unit == "KB") m = 1024
    else if (unit == "M" || unit == "MB") m = 1048576
    else if (unit == "G" || unit == "GB") m = 1073741824
    else exit 1
    printf "%d", n * m }'
}

case ${1:-} in
  enabled) enabled ;;
  check)
    enabled || { echo "No deferred components declared: nothing to check."; exit 0; }
    if ! dart run monorepo_toolkit pinisi sync --check; then
      echo "::error::The on-demand islands are out of step with the pubspec. Run \`dart run monorepo_toolkit pinisi sync --flavor <flavor>\` locally and commit what it changes (the deferred_components_loading_units.yaml golden, the base manifest, settings.gradle)." >&2
      exit 1
    fi ;;
  sizes)
    aab=${2:?usage: pinisi.sh sizes <aab>}
    enabled || { echo "No deferred components declared: no module sizes to report."; exit 0; }
    [[ -f $aab ]] || { echo "::error::No bundle at $aab" >&2; exit 1; }
    # `unzip -v`: Length Method Size Cmpr Date Time CRC-32 Name. Size is the
    # compressed size; the first path segment is the module.
    table=$(unzip -v "$aab" | awk '$2 ~ /^(Defl|Stored)/ && NF >= 8 {
      split($NF, p, "/"); size[p[1]] += $3 } END { for (m in size) printf "%s %d\n", m, size[m] }' | sort)
    base=$(awk '$1 == "base" { print $2 }' <<<"$table")
    {
      echo "### Bundle size (compressed)"
      echo
      echo "| Module | Size |"
      echo "|---|---|"
      while read -r module bytes; do
        [[ $module == META-INF || $module == BUNDLE-METADATA ]] && continue
        printf '| %s | %s KB |\n' "$module" "$(( (bytes + 512) / 1024 ))"
      done <<<"$table"
    } | tee -a "${GITHUB_STEP_SUMMARY:-/dev/null}"
    budget=${AAB_BASE_BUDGET:-$(sed -nE 's/^[[:space:]]*aab_base_budget:[[:space:]]*"?([0-9.]+ ?[A-Za-z]*)"?.*/\1/p' size_guard.yaml 2>/dev/null | head -1 || true)}
    if [[ -n $budget ]]; then
      limit=$(to_bytes "$budget") || { echo "::error::Cannot read the size budget \"$budget\". Use a number with B, KB, MB or GB." >&2; exit 1; }
      if (( ${base:-0} > limit )); then
        echo "::error::The base module is $(( base / 1024 )) KB, over the $budget budget. Move more of the app into on-demand islands, or raise the budget." >&2
        exit 1
      fi
      echo "Base module within the $budget budget."
    fi ;;
  *) echo "usage: pinisi.sh enabled|check|sizes <aab>" >&2; exit 2 ;;
esac
