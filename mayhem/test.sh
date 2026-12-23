#!/usr/bin/env bash
#
# mayhem/test.sh — RUNS upstream's gtest unit suite (api/c/tests/unit), built by mayhem/build.sh with the
# project's normal flags in build/tests. Asserts are upstream's own known-answer checks (load -> save
# round trips, canonical SMILES, layout, renderer, InChI...); an all-skipped or empty run is a failure.
set -uo pipefail
[ -n "${SOURCE_DATE_EPOCH:-}" ] || unset SOURCE_DATE_EPOCH
: "${SRC:=/mayhem}"
cd "$SRC"

emit_ctrf() {
  local tool="$1" passed="$2" failed="$3" skipped="${4:-0}" pending="${5:-0}" other="${6:-0}"
  local tests=$(( passed + failed + skipped + pending + other ))
  cat > "${CTRF_REPORT:-$SRC/ctrf-report.json}" <<JSON
{
  "results": {
    "tool": { "name": "$tool" },
    "summary": {
      "tests": $tests,
      "passed": $passed,
      "failed": $failed,
      "pending": $pending,
      "skipped": $skipped,
      "other": $other
    }
  }
}
JSON
  printf 'CTRF {"results":{"tool":{"name":"%s"},"summary":{"tests":%d,"passed":%d,"failed":%d,"pending":%d,"skipped":%d,"other":%d}}}\n' \
    "$tool" "$tests" "$passed" "$failed" "$pending" "$skipped" "$other"
  [ "$failed" -eq 0 ]
}

BIN="$SRC/build/tests/bin/indigo-api-unit-tests"
[ -x "$BIN" ] || BIN=$(find "$SRC/build/tests" -name indigo-api-unit-tests -type f -perm -u+x | head -1)
if [ -z "$BIN" ] || [ ! -x "$BIN" ]; then
  echo "unit-test binary missing: mayhem/build.sh should have built it" >&2
  emit_ctrf "gtest" 0 1 0
  exit 1
fi

LOG=$(mktemp)
ASAN_OPTIONS=detect_leaks=0 "$BIN" >"$LOG" 2>&1
cat "$LOG" | tail -40
passed=$(sed -n 's/^\[  PASSED  \] \([0-9]*\) test.*/\1/p' "$LOG" | tail -1)
failed=$(sed -n 's/^\[  FAILED  \] \([0-9]*\) test.*/\1/p' "$LOG" | tail -1)
skipped=$(sed -n 's/^\[  SKIPPED \] \([0-9]*\) test.*/\1/p' "$LOG" | tail -1)
passed=${passed:-0}; failed=${failed:-0}; skipped=${skipped:-0}
if [ "$passed" -eq 0 ]; then failed=$((failed + 1)); fi   # a run that executed nothing is not a pass
emit_ctrf "gtest" "$passed" "$failed" "$skipped"
