#!/bin/sh
# rerun.sh: re-run the proof of GHSA-f7f4-5w9j-23p2 (festivaltts4r) on your own machine.
# Needs Linux, git and ruby (with the test-unit gem, bundled with Ruby); the project's own tests run /bin/true and
# /bin/false, which macOS does not have. No network is used after the checkout in step 1;
# no festival, text2wave or lame is needed (the proof tests check that nothing is run through /bin/sh).
# This runs on your machine directly, not in the judge's locked box; the box's own runs are in proof/ (see RERUN.md).
# Usage: sh rerun.sh       WORK=<dir> keeps the checkout there.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
work=${WORK:-$(mktemp -d)}
src="$work/src"
wrong=0
tests='tests/p1/poc_ghsa_f7f4_5w9j_23p2_test.rb tests/p2/poc_ghsa_f7f4_5w9j_23p2_2_test.rb tests/v1/bp_attack_v_1_test.rb tests/v2/bp_attack_v_2_test.rb tests/v3/bp_attack_v_3_test.rb'

run_all() {  # every test file in the project's test folder, in one ruby process
  (cd "$src" && ruby -I. -Ilib -Itest -e 'ARGV.each { |f| require File.expand_path(f) }' $(find test -type f -name '*_test.rb' | sort))
}
expect() {  # $1 = PASS or FAIL; $2 = what is run; $3 = the log's name
  set +e; run_all >"$work/run-$3.log" 2>&1; code=$?; set -e
  if [ $code -eq 0 ]; then got=PASS; else got=FAIL; fi
  if [ "$got" = "$1" ]; then echo "  ok: $2: expected $1, got $got (exit $code; log $work/run-$3.log)"; else echo "  WRONG: $2: expected $1, got $got (exit $code; log $work/run-$3.log)"; wrong=1; fi
}

echo "== 1. the project at the tested commit (master@3efc420c8920), into $src"
git init -q "$src"
git -C "$src" fetch -q https://github.com/spejman/festivaltts4r master
git -C "$src" -c advice.detachedHead=false checkout -q 3efc420c8920a7760b0c6e7e1438463d428876db
echo "  commit $(git -C "$src" rev-parse HEAD)"
echo "== 2. the untouched code: the project's own tests"
expect PASS "untouched code, the project's own tests" untouched
echo "== 3. the untouched code with the proof test(s) added"
for t in $tests; do cp "$here/$t" "$src/test/"; echo "  proof test $t -> test/$(basename "$t")"; done
expect FAIL "untouched code + proof test(s): the bug shows" before
echo "== 4. the fixed code: git apply fix.diff, proof test(s) still there"
git -C "$src" apply "$here/fix.diff"
expect PASS "fixed code + proof test(s): the bug is gone, the project's tests still pass" after
if [ $wrong -eq 0 ]; then echo "RESULT: same as the judge: the proof fails before the fix and passes after it"; else echo "RESULT: NOT the same as the judge (see the WRONG line above)"; exit 1; fi
