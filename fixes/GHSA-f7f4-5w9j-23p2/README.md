# festivaltts4r: Command Injection

**Community fix — not from the official maker. Tested by the machine judge; the proof is in proof/.**

- Advisory: GHSA-f7f4-5w9j-23p2 · CVE-2016-10194 — https://nvd.nist.gov/vuln/detail/CVE-2016-10194 https://github.com/spejman/festivaltts4r/issues/1 https://github.com/spejman/festivaltts4r http://www.openwall.com/lists/oss-security/2017/01/31/14 http://www.openwall.com/lists/oss-security/2017/02/02/5
- Kind: rubygems (RubyGems) · package `festivaltts4r` · source spejman/festivaltts4r
- Affected versions: <=0.2.0 · tested on master@3efc420c8920 (0.2.0 has no tag)
- Fixed by the maker in: no release yet · fix sent to the maker: https://github.com/spejman/festivaltts4r/pull/2
- Machine judge: **fix_verified** (A pass · B pass · C pass · D pass · E pass) · runner server-grade, runsc, network none, CPU amd64

## What was wrong
`String#to_speech` and `String#to_mp3` built one shell command line from the spoken text, the language and the output file name (`echo "#{text}" | festival ...`), and `String.execute` handed it to `IO.popen`, so `/bin/sh` ran any commands hidden in those values. The fix stops building a shell command line: festival, text2wave and lame are started as argument lists with no shell, the text is fed to them on standard input, and the language and file name are checked and passed as single arguments. The same change is made in the `extras/festivaltts_on_rails` copy.

## Am I at risk?
If your app depends on the `festivaltts4r` gem (any version up to 0.2.0) and passes text, a language or a file name that someone else can influence, yes: `gem list festivaltts4r` or `grep festivaltts4r Gemfile.lock` shows whether it is installed. There is no look-only checker script for RubyGems in this folder yet.

## What is here
- `fix.diff` — the proven fix (2 file(s), +156 −18): `git apply fix.diff` from the root of a checkout of master@3efc420c8920
- `tests/` — the regression test(s) that fail before the fix and pass after
- `proof/` — the record and every artifact the judge read (it re-validates from here), with each box run's log, result and seal under `proof/artifacts/results/`
- `RERUN.md` — check it yourself: `sh rerun.sh` re-runs the proof (it fails on the untouched code, passes with `fix.diff`), `node verify-seals.mjs` checks the box's seals against `proof/seal-key.pub`

**Licence:** the upstream project states no licence; `fix.diff` is offered under the project's own licence.
