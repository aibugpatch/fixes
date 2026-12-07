#!/bin/sh
# rerun.sh: re-run the proof of GHSA-hj4g-4w36-x8hp (kraken testfs) on your own machine.
# Needs git and Go (1.24 or newer, as go.mod asks). Step 1 fetches the project and its Go modules; the tests themselves use no network
# beyond 127.0.0.1. To keep it quick this runs the affected package (./lib/backend/testfs/) only; the judge's box ran
# the project's whole suite (see RERUN.md). This runs on your machine directly, not in the judge's locked box.
# Usage: sh rerun.sh       WORK=<dir> keeps the checkout there.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
work=${WORK:-$(mktemp -d)}
src="$work/src"
wrong=0
tests='tests/p1/poc_ghsa_hj4g_4w36_x8hp_test.go tests/p2/poc_ghsa_hj4g_4w36_x8hp_2_test.go tests/v1/bp_attack_v_1_test.go tests/v2/bp_attack_v_2_test.go tests/v3/bp_attack_v_3_test.go'

run_all() {  # the affected package's tests
  (cd "$src" && go test -count=1 ./lib/backend/testfs/)
}
expect() {  # $1 = PASS or FAIL; $2 = what is run; $3 = the log's name
  set +e; run_all >"$work/run-$3.log" 2>&1; code=$?; set -e
  if [ $code -eq 0 ]; then got=PASS; else got=FAIL; fi
  if [ "$got" = "$1" ]; then echo "  ok: $2: expected $1, got $got (exit $code; log $work/run-$3.log)"; else echo "  WRONG: $2: expected $1, got $got (exit $code; log $work/run-$3.log)"; wrong=1; fi
}

echo "== 1. the project at the tested commit (v0.1.37, 398781c90792), into $src"
git init -q "$src"
git -C "$src" fetch -q https://github.com/uber/kraken 398781c907929e247984298504cc26428a1417ff
git -C "$src" -c advice.detachedHead=false checkout -q 398781c907929e247984298504cc26428a1417ff
echo "  commit $(git -C "$src" rev-parse HEAD)"
(cd "$src" && go mod download)
echo "== 2. the untouched code: the package's own tests"
expect PASS "untouched code, the package's own tests" untouched
echo "== 3. the untouched code with the proof test(s) added"
for t in $tests; do cp "$here/$t" "$src/lib/backend/testfs/"; echo "  proof test $t -> lib/backend/testfs/$(basename "$t")"; done
expect FAIL "untouched code + proof test(s): the bug shows" before
echo "== 4. the fixed code: git apply fix.diff, proof test(s) still there"
git -C "$src" apply "$here/fix.diff"
expect PASS "fixed code + proof test(s): the bug is gone, the package's tests still pass" after
if [ $wrong -eq 0 ]; then echo "RESULT: same as the judge: the proof fails before the fix and passes after it"; else echo "RESULT: NOT the same as the judge (see the WRONG line above)"; exit 1; fi
