# Check GHSA-hj4g-4w36-x8hp yourself

## Re-run the proof

`rerun.sh` fetches the project at the tested commit (v0.1.37, 398781c90792) and its Go modules, then runs the affected package's tests (`./lib/backend/testfs/`):

1. the package's own tests on the untouched code: expect **PASS**
2. the same with the proof tests from `tests/` added: expect **FAIL** (the bug shows)
3. the same after `git apply fix.diff`: expect **PASS** (the bug is gone, the package's tests still pass)

Needs git and Go 1.24 or newer (the project's go.mod asks for it). It runs on your machine directly, not in the judge's locked box, and only the affected package; the box ran the project's whole suite (`go test ./...`), listed below as `suite-base` and `suite-fixed`.

```
git clone --filter=blob:none --no-checkout https://github.com/aibugpatch/fixes.git bp-fix && cd bp-fix && git sparse-checkout set fixes/GHSA-hj4g-4w36-x8hp && git checkout HEAD
cd fixes/GHSA-hj4g-4w36-x8hp && sh rerun.sh
```

## Check the box's seals

Each box run's raw result (`result.json`: exit codes, image, limits, and the sha256 of its logs and report) was sealed on arrival by the small server with ed25519. `verify-seals.mjs` (Node 18 or newer, no packages) checks every seal against `proof/seal-key.pub`, the result's sha256, and every log and report the result names.

```
node verify-seals.mjs
```

The record (`proof/fix-record.json`) is not signed itself: the judge re-derives every gate from these sealed results.

## Every box run

| run | code | purpose | exit | files |
|---|---|---|---|---|
| accept-1 | untouched | suite | 0 | [log](proof/artifacts/results/accept-1/logs/test.log) · [result](proof/artifacts/results/accept-1.result.json) · [seal](proof/artifacts/results/accept-1.seal.json) |
| accept-2 | untouched | suite | 0 | [log](proof/artifacts/results/accept-2/logs/test.log) · [result](proof/artifacts/results/accept-2.result.json) · [seal](proof/artifacts/results/accept-2.seal.json) |
| before-p1-1 | untouched | proof | 1 | [log](proof/artifacts/results/before-p1-1/logs/test.log) · [result](proof/artifacts/results/before-p1-1.result.json) · [seal](proof/artifacts/results/before-p1-1.seal.json) |
| before-p1-2 | untouched | proof | 1 | [log](proof/artifacts/results/before-p1-2/logs/test.log) · [result](proof/artifacts/results/before-p1-2.result.json) · [seal](proof/artifacts/results/before-p1-2.seal.json) |
| before-p1-3 | untouched | proof | 1 | [log](proof/artifacts/results/before-p1-3/logs/test.log) · [result](proof/artifacts/results/before-p1-3.result.json) · [seal](proof/artifacts/results/before-p1-3.seal.json) |
| before-p2-1 | untouched | proof | 1 | [log](proof/artifacts/results/before-p2-1/logs/test.log) · [result](proof/artifacts/results/before-p2-1.result.json) · [seal](proof/artifacts/results/before-p2-1.seal.json) |
| before-p2-2 | untouched | proof | 1 | [log](proof/artifacts/results/before-p2-2/logs/test.log) · [result](proof/artifacts/results/before-p2-2.result.json) · [seal](proof/artifacts/results/before-p2-2.seal.json) |
| before-p2-3 | untouched | proof | 1 | [log](proof/artifacts/results/before-p2-3/logs/test.log) · [result](proof/artifacts/results/before-p2-3.result.json) · [seal](proof/artifacts/results/before-p2-3.seal.json) |
| before-v1-1 | untouched | proof | 1 | [log](proof/artifacts/results/before-v1-1/logs/test.log) · [result](proof/artifacts/results/before-v1-1.result.json) · [seal](proof/artifacts/results/before-v1-1.seal.json) |
| before-v1-2 | untouched | proof | 1 | [log](proof/artifacts/results/before-v1-2/logs/test.log) · [result](proof/artifacts/results/before-v1-2.result.json) · [seal](proof/artifacts/results/before-v1-2.seal.json) |
| before-v1-3 | untouched | proof | 1 | [log](proof/artifacts/results/before-v1-3/logs/test.log) · [result](proof/artifacts/results/before-v1-3.result.json) · [seal](proof/artifacts/results/before-v1-3.seal.json) |
| before-v2-1 | untouched | proof | 1 | [log](proof/artifacts/results/before-v2-1/logs/test.log) · [result](proof/artifacts/results/before-v2-1.result.json) · [seal](proof/artifacts/results/before-v2-1.seal.json) |
| before-v2-2 | untouched | proof | 1 | [log](proof/artifacts/results/before-v2-2/logs/test.log) · [result](proof/artifacts/results/before-v2-2.result.json) · [seal](proof/artifacts/results/before-v2-2.seal.json) |
| before-v2-3 | untouched | proof | 1 | [log](proof/artifacts/results/before-v2-3/logs/test.log) · [result](proof/artifacts/results/before-v2-3.result.json) · [seal](proof/artifacts/results/before-v2-3.seal.json) |
| before-v3-1 | untouched | proof | 1 | [log](proof/artifacts/results/before-v3-1/logs/test.log) · [result](proof/artifacts/results/before-v3-1.result.json) · [seal](proof/artifacts/results/before-v3-1.seal.json) |
| before-v3-2 | untouched | proof | 1 | [log](proof/artifacts/results/before-v3-2/logs/test.log) · [result](proof/artifacts/results/before-v3-2.result.json) · [seal](proof/artifacts/results/before-v3-2.seal.json) |
| before-v3-3 | untouched | proof | 1 | [log](proof/artifacts/results/before-v3-3/logs/test.log) · [result](proof/artifacts/results/before-v3-3.result.json) · [seal](proof/artifacts/results/before-v3-3.seal.json) |
| suite-base | untouched | suite | 0 | [log](proof/artifacts/results/suite-base/logs/test.log) · [result](proof/artifacts/results/suite-base.result.json) · [seal](proof/artifacts/results/suite-base.seal.json) |
| after-1 | fixed | proof | 0 | [log](proof/artifacts/results/after-1/logs/test.log) · [result](proof/artifacts/results/after-1.result.json) · [seal](proof/artifacts/results/after-1.seal.json) |
| after-2 | fixed | proof | 0 | [log](proof/artifacts/results/after-2/logs/test.log) · [result](proof/artifacts/results/after-2.result.json) · [seal](proof/artifacts/results/after-2.seal.json) |
| after-3 | fixed | proof | 0 | [log](proof/artifacts/results/after-3/logs/test.log) · [result](proof/artifacts/results/after-3.result.json) · [seal](proof/artifacts/results/after-3.seal.json) |
| suite-fixed | fixed | suite | 0 | [log](proof/artifacts/results/suite-fixed/logs/test.log) · [result](proof/artifacts/results/suite-fixed.result.json) · [seal](proof/artifacts/results/suite-fixed.seal.json) |
| attack-a7-fixed | fixed | attack | 0 | [log](proof/artifacts/results/attack-a7-fixed/logs/test.log) · [result](proof/artifacts/results/attack-a7-fixed.result.json) · [seal](proof/artifacts/results/attack-a7-fixed.seal.json) |
| attack-a8-fixed | fixed | attack | 0 | [log](proof/artifacts/results/attack-a8-fixed/logs/test.log) · [result](proof/artifacts/results/attack-a8-fixed.result.json) · [seal](proof/artifacts/results/attack-a8-fixed.seal.json) |
