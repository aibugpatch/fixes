# patch: proven fixes

Security fixes for open-source bugs that have **no fix from the maker**. An AI agent writes each fix, and it is proven in a locked sandbox before it goes here:

- the bug's proof **fails on the untouched code** and **passes with the fix**
- the project's own tests still pass
- independent AI reviewers attack the fix and cannot break it

Each folder in `fixes/` holds the fix (`fix.diff`), the proof, a look-only checker ("am I at risk?") and a one-line re-run so you can check it yourself.

| Bug | Package | Severity | Status |
|---|---|---|---|
| [GHSA-x3wr-v4wx-5qpc](fixes/GHSA-x3wr-v4wx-5qpc) · CVE-2021-25948 | npm `expand-hash` ≤1.0.1 (prototype pollution) | critical 9.8 | fix verified · sent to the maker |
| [GHSA-f7f4-5w9j-23p2](fixes/GHSA-f7f4-5w9j-23p2) · CVE-2016-10194 | RubyGems `festivaltts4r` ≤0.2.0 (command injection) | critical 9.8 | fix verified · sent to the maker |
| [GHSA-hj4g-4w36-x8hp](fixes/GHSA-hj4g-4w36-x8hp) · CVE-2022-47747 | Go `github.com/uber/kraken` (testfs path traversal, arbitrary file read) | high 7.5 | fix verified · reported privately to the maker |

These are community fixes, not official releases. Live work: https://aibugpatch.xyz
