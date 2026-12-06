#!/bin/sh
# rerun.sh: re-run the machine judge's proof of GHSA-x3wr-v4wx-5qpc (expand-hash) on your own machine.
# Needs git and docker. The network is used only to fetch the project and its dependencies (steps 1-3); every test
# run (steps 4-6) has no network at all (docker --network none), as in the judge's locked box.
# Usage: sh rerun.sh       WORK=<dir> keeps the checkout there; PROOF_DIR=<dir> puts the proof tests in that project folder.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
work=${WORK:-$(mktemp -d)}
src="$work/src"
image='bp-rerun-node'
wrong=0

box() {  # $1 = bridge (network on) or none; $2 = the commands, run in the project folder inside the toolbox image
  docker run --rm --network "$1" --cpus 2 --memory 4096m --pids-limit 2048 --user "$(id -u):$(id -g)" -e HOME=/tmp -e 'CI=true' -e 'npm_config_audit=false' -e 'npm_config_fund=false' -e 'npm_config_update_notifier=false' -e 'npm_config_cache=/work/.bp-cache/npm' -e 'YARN_CACHE_FOLDER=/work/.bp-cache/yarn' -e 'npm_config_store_dir=/work/.bp-cache/pnpm-store' -e 'NODE_ENV=test' -v "$src:/work" -w /work "$image" sh -ec "$2"
}
expect() {  # $1 = PASS or FAIL; $2 = what is run; $3 = the log's name
  set +e; box none 'true && mkdir -p .bp-results && npx mocha --reporter xunit --reporter-options output=.bp-results/junit.xml' >"$work/run-$3.log" 2>&1; code=$?; set -e
  if [ $code -eq 0 ]; then got=PASS; else got=FAIL; fi
  if [ "$got" = "$1" ]; then echo "  ok: $2: expected $1, got $got (exit $code; log $work/run-$3.log)"; else echo "  WRONG: $2: expected $1, got $got (exit $code; log $work/run-$3.log)"; wrong=1; fi
}
test_dir() {  # the folder most of the project's test files live in
  git -C "$src" ls-files | grep -Ev '(^|/)(node_modules|vendor|\.git|testdata|fixtures?)/' | grep / | grep -E '(^|/)(tests?|spec|__tests__)/|(^|/)test_[^/]*$|_test\.[A-Za-z]+$|\.(test|spec)\.[A-Za-z]+$' | sed 's|/[^/]*$||' | sort | uniq -c | awk '{print $1, length($2), $2}' | sort -k1,1nr -k2,2n -k3,3 | awk 'NR==1{print $3}'
}
place() {  # $1 = the proof test in this folder; $2 = its place in the project (empty = the project's test folder)
  to=$2
  if [ -z "$to" ]; then d=${PROOF_DIR:-$(test_dir)}; to="${d:-.}/$(basename "$1")"; fi
  mkdir -p "$src/$(dirname "$to")"; cp "$here/$1" "$src/$to"; echo "  proof test $1 -> $to"
}

echo "== 1. the project at the tested version (1.0.1), into $src"
git init -q "$src"
for t in 'v1.0.1' '1.0.1'; do git -C "$src" fetch -q --depth 1 'https://github.com/doowb/expand-hash' "refs/tags/$t" 2>/dev/null && break; done
git -C "$src" -c advice.detachedHead=false checkout -q FETCH_HEAD
echo "  commit $(git -C "$src" rev-parse HEAD)"
echo "== 2. the toolbox image (node: rerun/Dockerfile FROM node:24.22.2-bookworm-slim@sha256:01d566e8d94d8c619591d78652babfccd3c6992a3dffa9ed5ab39e11cf6c70e9)"
docker build -q -t "$image" --build-arg 'BASE=node:24.22.2-bookworm-slim@sha256:01d566e8d94d8c619591d78652babfccd3c6992a3dffa9ed5ab39e11cf6c70e9' "$here/rerun" >/dev/null
echo "== 3. install the project's dependencies (the only step with network)"
box bridge 'npm install && true' >"$work/install.log" 2>&1 || { echo "  install failed: see $work/install.log"; exit 2; }
echo "== 4. the untouched code: the project's own tests"
expect PASS "untouched code, the project's own tests" untouched
echo "== 5. the untouched code with the proof test(s) added"
place 'tests/p1/poc_ghsa_x3wr_v4wx_5qpc.test.js' ''
place 'tests/p2/poc_ghsa_x3wr_v4wx_5qpc_2.test.js' ''
place 'tests/v1/bp_attack_v_1.test.js' ''
place 'tests/v2/bp_attack_v_2.test.js' ''
place 'tests/v3/bp_attack_v_3.test.js' ''
expect FAIL "untouched code + proof test(s): the bug shows" before
echo "== 6. the fixed code: git apply fix.diff, proof test(s) still there"
git -C "$src" apply "$here/fix.diff"
expect PASS "fixed code + proof test(s): the bug is gone, the project's tests still pass" after
if [ $wrong -eq 0 ]; then echo "RESULT: same as the judge: the proof fails before the fix and passes after it"; else echo "RESULT: NOT the same as the judge (see the WRONG line above)"; exit 1; fi
