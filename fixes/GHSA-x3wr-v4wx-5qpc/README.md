# expand-hash: Prototype Pollution

**Community fix — not from the official maker. Tested by the machine judge; the proof is in proof/.**

- Advisory: GHSA-x3wr-v4wx-5qpc · CVE-2021-25948 — https://nvd.nist.gov/vuln/detail/CVE-2021-25948 https://github.com/doowb/expand-hash https://github.com/doowb/expand-hash/blob/556913f6c2f05848110b5b8261cfc78e5ce3dc77/index.js#L19 https://www.whitesourcesoftware.com/vulnerability-database/CVE-2021-25948
- Kind: npm (npm) · package `expand-hash` · source doowb/expand-hash
- Affected versions: <=1.0.1 · tested on 1.0.1
- Fixed by the maker in: no release yet
- Machine judge: **fix_verified** (A pass · B pass · C pass · D pass · E pass) · runner server-grade, runsc, network none, CPU amd64

## Am I at risk?
```
curl -fsSL https://raw.githubusercontent.com/brbaiapp/bug-patcher-test-fixes/c56bb6c2fa0ca5a7cb2bb8ce3761bd3cb768825e/fixes/GHSA-x3wr-v4wx-5qpc/checker/check.sh | sh -s
```
SHA-256 of check.sh: `d3357bda685cdce747170a67272e6dc347d1b3d7057abcb759f5630804f57f72` — it only reads installed versions: no network, no writes. Exit 0 not at risk · 1 at risk · 2 could not tell.

## What is here
- `fix.diff` — the proven fix (1 file(s), +7 −2): `git apply fix.diff` from the root of a checkout of the affected version
- `tests/` — the regression test(s) that fail before the fix and pass after
- `checker/` — the look-only checker · `proof/` — the record and every artifact the judge read (it re-validates from here), with each box run's log, result and seal under `proof/artifacts/results/`
- `RERUN.md` — check it yourself: `sh rerun.sh` re-runs the proof (it fails on the untouched code, passes with `fix.diff`), `node verify-seals.mjs` checks the box's seals against `proof/seal-key.pub`

**Licence:** the upstream project is unknown; `fix.diff` is offered under the same licence.
