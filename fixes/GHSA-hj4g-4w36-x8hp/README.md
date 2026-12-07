# kraken: arbitrary file read via testfs (path traversal)

**Community fix — not from the official maker. Tested by the machine judge; the proof is in proof/.**

- Advisory: GHSA-hj4g-4w36-x8hp · CVE-2022-47747 · GO-2023-1505 — https://github.com/advisories/GHSA-hj4g-4w36-x8hp https://nvd.nist.gov/vuln/detail/CVE-2022-47747 https://github.com/uber/kraken/issues/333
- Kind: go (Go) · package `github.com/uber/kraken` · source uber/kraken
- Affected versions: <=0.1.4 per the advisory; v0.1.37 (the newest release) still has the affected code · tested on v0.1.37 (398781c90792) and on master@146b9c8a6393
- Fixed by the maker in: no release yet · fix reported privately to the maker (uber/kraken) on 7 Dec 2026 through GitHub private vulnerability reporting
- Machine judge: **fix_verified** (A pass · B pass · C pass · D pass · E pass) · runner server-grade, runsc, network none, CPU amd64

## What was wrong
The testfs backend server (`lib/backend/testfs/server.go`) turned the name in a request (`/files/<name>`, `/list/<prefix>`) into a file path with `filepath.Join(s.dir, name)`, after rewriting `:` to `/`. A name with `..` segments (plain, `:`-separated or percent-encoded) resolved outside the server's storage folder, so a request could read, stat, list or write files anywhere the process could reach. The fix makes `Server.path` check that the resolved path is the storage folder or inside it, and answer 404 otherwise; the stat, download, upload and list handlers all go through it.

## Am I at risk?
If you run Kraken's testfs backend server (it is meant for tests) where someone else can send it requests, yes. `grep -r testfs` in your Kraken config, or `go list -m github.com/uber/kraken` in a module that imports it, shows whether it is in use. There is no look-only checker script for Go in this folder yet.

## What is here
- `fix.diff` — the proven fix (1 file, +28 −8): `git apply fix.diff` from the root of a checkout of v0.1.37 (it also applies clean on master@146b9c8a6393)
- `tests/` — the regression tests that fail before the fix and pass after
- `proof/` — the record and every artifact the judge read (it re-validates from here), with each box run's log, result and seal under `proof/artifacts/results/`
- `RERUN.md` — check it yourself: `sh rerun.sh` re-runs the proof (it fails on the untouched code, passes with `fix.diff`), `node verify-seals.mjs` checks the box's seals against `proof/seal-key.pub`

**Licence:** the upstream project is Apache-2.0; `fix.diff` is offered under the project's own licence.
