#!/bin/sh
# bug-patcher LOOK-ONLY checker for GHSA-x3wr-v4wx-5qpc (expand-hash, a JavaScript package from npm) — made 2026-12-02T19:12:22Z.
# What it does: finds every installed copy of the package — node_modules folders under your home, /opt, /srv, /var/www,
# /app, /usr/src and the global npm folders (or only under the folders you name), and the copies your distribution
# installed (/usr/share/nodejs, /usr/lib/nodejs, /usr/lib/<triplet>/nodejs) — reads the version in each copy's own
# package.json, and compares it
# with the affected versions written inside this file: the listed versions first, then the affected ranges, with npm's
# own version order (semver). Every place it could not read is named on a "could not check:" line, and the answer for it
# is "could not tell", never "not at risk". A link is followed (a linked folder is searched where it points, once; a
# linked package.json is read); "/" named is searched whole, the kernel's /proc and /sys left out and named; a home
# folder that is / is not searched unless / is named (a note says so).
# What it never does: no network, no file written, no sudo, nothing changed. POSIX sh, find, grep and awk only.
# Run it as:   curl -fsSL <this file's address> | sh -s -- [--seconds N] [folder …]
#   --seconds N   how long one search step may take (default 20; a bigger number for a very big disk); a step that
#                 does not stop when its time is up is killed 2 seconds later, and is named as not finished
# Last line and exit code: "✅ NOT AT RISK <package> <version>" (0) · "❌ AT RISK <package> <version> — fixed in <version>"
# (1) · "❓ COULD NOT TELL <reason>" (2).
set -f
BUG='GHSA-x3wr-v4wx-5qpc'
PKG='expand-hash'
FIXED_HINT=''
# one rule per line, tab-separated: range<TAB>name<TAB>introduced<TAB>fixed<TAB>last_affected  or  exact<TAB>name<TAB>version
TABLE='range	expand-hash			1.0.1'
# npm's version grammar (node-semver): a leading "v" or "=", any build metadata, numbers up to 2^53-1, 256 characters
SV_ALLOWV=1
SV_ALLOWEQ=1
SV_BUILD=any
SV_MAXNUM=9007199254740991
SV_MAXLEN=256
STEP_SECONDS=20

# ==== BEGIN the shared checker library (packages/kinds/_semver/checker-lib.sh: the npm, cargo and go checkers carry it
# word for word; _semver/test/checker-lib.test.ts holds them equal). POSIX sh and awk only (dash, busybox, bash): no
# here-document (bash may make a temp file for one), no temp file, no network, no write. ====
# The rules every K1 checker keeps (lead rulings L-ST-11, L-ST2-a, L-ST2-b, L-ST2-d, PLAN-V2 10.11 and 10.12): every
# place it could not read — a folder or file the system refused, anywhere; a search its time limit ended before it
# finished; a program or list whose reading did not reach its end, or whose form it does not know — is named on ONE
# "could not check:" line, and the answer for it is "could not tell", never "not at risk". An install AT RISK found
# anywhere still gives AT RISK (the line is printed too).
# Names (review round 3, p1 #1 / p4 #1): POSIX sh has no local variables, so a name a function sets is set for its
# callers too. Each library function's own variables start with its own mark (_ti_ timed, _ta_ timed_awk, _br_ bin_read,
# _ul_ unread_line, _sl_ scan_lines, _ar_ add_root, _pw_ place_why, _dr_ default_roots, _fo_ follow_link, _re_
# read_elsewhere, _ju_ judge, _fi_ finish), which no template uses; shared state and outputs are in CAPITALS, plus
# follow_link's _fl. _semver/sh-scope.ts holds the rule for the library and each whole template (checker-lib.test.ts):
# no function sets a name that a function calling it, or the main code, uses.
LC_ALL=C
export LC_ALL
NL='
'
TAB='	'
UNREAD=''
FOUND=''
NOTES=''
SEARCHED=''
PATHS=''
# the mark BIN_READ puts after a file's last byte (this run's own: a file cannot know it in advance)
BP_MARK="@@BP-END-OF-FILE-$$"

note_unread() { case "$NL$UNREAD" in *"$NL$1$TAB"*) ;; *) UNREAD="$UNREAD$1$TAB$2$NL" ;; esac; }
note_found() { case "$NL$FOUND" in *"$NL$1$TAB$2$TAB$3$TAB"*) ;; *) FOUND="$FOUND$1$TAB$2$TAB$3$TAB$4$NL" ;; esac; }
note() { NOTES="$NOTES$1$NL"; }

# timed SECONDS COMMAND...: the command's output (stdout and stderr), then — only when it did not end well — ONE last
# line, always on a line of its own: "@@BP-END@@ timeout" when its time ran out (it is sent TERM, and KILL 2 seconds later if it is still there),
# "@@BP-END@@ signal N" when something else stopped it with signal N (out of memory, a kill), "@@BP-END@@ code N" when it
# ended with code N (not 0). Whether a code is fine is the caller's (grep: 1 = nothing matched). The watchdog and its sleep
# end too, so nothing is left running. Only the command itself is stopped: a caller whose command starts children that
# hold its output KILLs them itself before it ends (BIN_READ, BATCH_GREP). Its stdin is /dev/null (a command that read
# the checker's own stdin would eat the script, which `sh -s` reads from there): timed_awk gives awk its input on fd 3.
# Two limits, both on the safe side (review round 2, p1 B5): a command that ends in the very instant its time runs out
# can be reported as "timeout" (the watchdog's TERM reaches it before this shell has collected its end) — a "could not
# tell" for a read that did finish, never a finished read for one that did not; and the watchdog signals the command's
# process id only until this shell has collected it, except for that same instant (it is TERMed right after), so a
# process id the system hands to another process is not signalled.
timed() {
  _ti_s=$1
  shift
  "$@" 2>&1 &
  _ti_p=$!
  (
    _ti_f=0
    trap 'kill "$_ti_w" 2>/dev/null; exit "$_ti_f"' TERM
    sleep "$_ti_s" >/dev/null 2>&1 &
    _ti_w=$!
    wait "$_ti_w" 2>/dev/null
    _ti_f=3
    kill -TERM "$_ti_p" 2>/dev/null || exit 0
    sleep 2 >/dev/null 2>&1 &
    _ti_w=$!
    wait "$_ti_w" 2>/dev/null
    kill -KILL "$_ti_p" 2>/dev/null
    exit 3
  ) >/dev/null 2>&1 &
  _ti_k=$!
  wait "$_ti_p" 2>/dev/null
  _ti_st=$?
  kill -TERM "$_ti_k" 2>/dev/null
  wait "$_ti_k" 2>/dev/null
  _ti_wd=$?
  # the end line starts on a line of its own: a command stopped in the middle of a line leaves that line unfinished (seen:
  # a Go program's read stopped at its time limit on busybox, review round 1 — the end line was glued to it, so the
  # stop was not seen)
  if [ "$_ti_wd" -eq 3 ]; then printf '\n@@BP-END@@ timeout\n'
  elif [ "$_ti_st" -gt 128 ]; then printf '\n@@BP-END@@ signal %s\n' "$((_ti_st - 128))"
  elif [ "$_ti_st" -ne 0 ]; then printf '\n@@BP-END@@ code %s\n' "$_ti_st"
  fi
  return 0
}
# ended OUTPUT: how a timed command ended — ENDED = "" (well), "timeout", "signal N" or "code N" — and BODY = its output
# without that last line. For short outputs (one file read); a search's long output goes through scan_lines.
ended() {
  ENDED=''
  BODY=$1
  case "$1" in
    "@@BP-END@@ "*) ENDED=${1#@@BP-END@@ }; BODY='' ;;
    *"$NL@@BP-END@@ "*) ENDED=${1##*"$NL"@@BP-END@@ }; BODY=${1%"$NL"@@BP-END@@ *} ;;
  esac
}
# why_ended ENDED: the words for a read that did not end well
why_ended() {
  case "$1" in
    timeout) printf 'it did not open within %s seconds (run the check again with --seconds and a bigger number)' "$STEP_SECONDS" ;;
    signal*) printf 'reading it was stopped by %s before it ended' "$1" ;;
    *) printf 'reading it failed (%s)' "$1" ;;
  esac
}
# timed_awk INPUT PROGRAM [awk option …]: awk PROGRAM over INPUT within one step's time limit, like every other step (the
# input through a pipe on fd 3, never an argument, so a long list fits) → ENDED and BODY, as `ended` sets them.
timed_awk() {
  _ta_i=$1
  _ta_g=$2
  shift 2
  ended "$(printf '%s\n' "$_ta_i" | { exec 3<&0; timed "$STEP_SECONDS" sh -c '_g=$1; shift; exec awk "$@" "$_g" <&3' sh "$_ta_g" "$@"; })"
}

# BIN_READ (run by timed as: sh -c "$BIN_READ" sh FILE PATTERN MARK [EXTRA]): a program file with its zero bytes turned into
# byte 1, through ONE grep that prints each match with its line number (-n -o); after the file's last byte tr's own end is
# written ("MARK <tr's exit code>", on a line of its own), and grep prints that line too. busybox's grep and awk end a line
# at a zero byte and are many times slower over the millions of short lines that makes (a 113 MB Go program: 52 s → 7 s,
# lane K1 self-check fix); GNU and BSD ones read either way. Only grep holds the output (tr's side writes to grep, its
# messages to /dev/null); the end mark is grep's SECOND pattern (-e), never an alternative of the first: busybox's regex
# engine took three times as long over a 113 MB program with it as an alternative (review round 1, measured: 9 s against
# 3 s). EXTRA, when given, is one more pattern the same way (grep's third -e): on busybox it cost nothing measurable
# where one more alternative of PATTERN cost 75 % more (review round 2, p3 #6: 12.6 s against 13.2 s and 23 s over a
# 113 MB program, lanes/K1/check/review2/goexit/). When timed stops the step, grep is KILLed before BIN_READ ends (a grep
# that ignores TERM cannot outlive the step), and tr ends on its next write. bin_read FILE PATTERN [EXTRA]: BIN_READ in
# the step's time limit →
# BODY (grep's lines, the end mark taken off), only when tr read the WHOLE file (its end mark is the last line and says
# 0); otherwise FILE is named as unread with why, and it returns 1.
BIN_READ='trap '"'"'kill -KILL "$p" 2>/dev/null; exit 143'"'"' TERM
{ tr "\\000" "\\001" < "$1"; printf "\\n%s %s\\n" "$3" "$?"; } 2>/dev/null | grep -a -n -o -E -e "$2" -e "^$3 [0-9]+\$" ${4:+-e} ${4:+"$4"} &
p=$!
wait "$p" 2>/dev/null'
bin_read() {
  ended "$(timed "$STEP_SECONDS" sh -c "$BIN_READ" sh "$1" "$2" "$BP_MARK" ${3:+"$3"})"
  if [ -n "$ENDED" ]; then note_unread "$1" "$(why_ended "$ENDED")"; return 1; fi
  case "$BODY" in
    *"$NL"*) _br_l=${BODY##*"$NL"}; _br_b=${BODY%"$NL"*} ;;
    *) _br_l=$BODY; _br_b='' ;;
  esac
  case "$_br_l" in
    *:"$BP_MARK 0") BODY=$_br_b; return 0 ;;
    *:"$BP_MARK "*) note_unread "$1" "reading it failed (tr ended with code ${_br_l##* } before the end of the file)" ;;
    *) note_unread "$1" "reading it was cut short (the read did not reach the end of the file)" ;;
  esac
  return 1
}

# BATCH_GREP (run by find -exec for each batch of files: sh -c "$BATCH_GREP" sh OPTIONS PATTERNS SECONDS ROOT FILE…):
# `grep -l OPTIONS -e PATTERNS` (PATTERNS: one per line) in its own time limit, so a batch find started cannot outlive
# the search step by more than one step after find itself is stopped (a child of find is not stopped with it). Codes:
# 0 = read (found or not); 2 = grep's own error (grep names the file) or a batch stopped before its end (ROOT named
# here, as find names a place: "grep: ROOT: why").
BATCH_GREP='o=$1; e=$2; s=$3; r=$4; shift 4
grep -l $o -e "$e" "$@" &
g=$!
( trap '"'"'kill "$w" 2>/dev/null; exit 0'"'"' TERM; sleep "$s" >/dev/null 2>&1 & w=$!; wait "$w"; kill -KILL "$g" 2>/dev/null ) >/dev/null 2>&1 &
k=$!
wait "$g" 2>/dev/null
c=$?
kill -TERM "$k" 2>/dev/null
wait "$k" 2>/dev/null
case "$c" in 0|1) exit 0 ;; 2) exit 2 ;; esac
echo "grep: $r: a batch of files under it was not read to its end (code $c, after the time limit of one search step or a signal)" >&2
exit 2'

# A message of find, grep or awk ("find: '/x': Permission denied", "grep: /x: Permission denied") → the place it could
# not read, with why. A line in no known form is named as it is (never dropped). Return 1 for a message it leaves out on
# purpose (a file or folder gone while the search ran: "No such file"), 0 when it named a place.
unread_line() {
  _ul_m=${1#*: }
  _ul_w=${_ul_m##*: }
  _ul_p=${_ul_m%: *}
  _ul_p=${_ul_p#\'}
  _ul_p=${_ul_p%\'}
  case "$_ul_p" in
    /*) ;;
    *) note_unread "$1" "a message of the search that names no place it read"; return 0 ;;
  esac
  case "$_ul_w" in
    *ermission*) note_unread "$_ul_p" "the system refused to open it (no right to read it as this user)" ;;
    *'No such file'*|*'Not a directory'*) return 1 ;;
    *) note_unread "$_ul_p" "could not be read: $_ul_w" ;;
  esac
  return 0
}

# scan_lines OUTPUT PLACE [CODES]: a timed search's output → PATHS (the output itself: its callers take the lines that
# start with "/", so a long list is never copied line by line); each message → the place it names, unread; its time
# running out or a signal → PLACE named as a search that did not finish (and its last line, if the stop cut it, left
# out: never a piece of a path read as a place); an exit code not in CODES (default "0") with no message to explain it →
# PLACE named too (a search that died in silence is never read as a finished one).
scan_lines() {
  PATHS=$1
  # a stop (time limit, signal) may cut the line being written: the line right before the FIRST end line is left out —
  # unless an empty line shows the output had ended at a line's end. Lines after the end line still count: a child the
  # search started (find -exec) can write its message after the search itself was stopped (seen in review round 1).
  case "$1" in
    "@@BP-END@@ "*|*"$NL$NL@@BP-END@@ "*) ;;
    *"$NL@@BP-END@@ "*)
      _sl_p=${1%%"$NL"@@BP-END@@ *}
      _sl_r=${1#"$_sl_p"}
      case "$_sl_p" in *"$NL"*) _sl_p=${_sl_p%"$NL"*} ;; *) _sl_p='' ;; esac
      PATHS="$_sl_p$_sl_r" ;;
  esac
  _sl_m=0
  _sl_x=''
  _sl_so=$IFS
  IFS=$NL
  for _sl_l in $PATHS; do
    case "$_sl_l" in
      /*) ;;
      '@@BP-END@@ timeout') note_unread "$2" "the search here did not finish within $STEP_SECONDS seconds (run the check again with --seconds and a bigger number)" ;;
      '@@BP-END@@ signal '*) note_unread "$2" "the search here was stopped by ${_sl_l#@@BP-END@@ } before it finished" ;;
      '@@BP-END@@ code '*) _sl_x=${_sl_l#@@BP-END@@ code } ;;
      # a message explains a code only when it named a place: a file gone during the walk does not explain a search
      # that then died in silence (review round 3, p1 follow-up 7)
      *) unread_line "$_sl_l" && _sl_m=1 ;;
    esac
  done
  IFS=$_sl_so
  if [ -n "$_sl_x" ] && [ "$_sl_m" = 0 ]; then
    case " ${3:-0} " in *" $_sl_x "*) ;; *) note_unread "$2" "the search here ended with code $_sl_x and no message: it may not have finished" ;; esac
  fi
}

# add_root PLACE: a folder to search, once. Its real place (`pwd -P`) decides: a folder inside one already listed is
# searched with it, so a link that leads back into a searched folder ends there (no loop). A link to a folder is searched
# where it points. "/" — named by the person, or a link they named — is searched whole (the kernel's /proc and /sys are
# left out by each search and named). NEXT_ROOTS: the folders still to search (each search loop takes them in order,
# and a link a search finds adds its folder here: follow_link).
# A place that is not a folder is not searched (the caller reads a file it named itself); a place the system will not
# even let this user look at — a folder on the way to it refuses entry, so it cannot tell whether the place is there —
# is NAMED as unread, never dropped as if absent (review round 2, p1 B1: `[ -d ]` is false for both).
SEEN_ROOTS=''
NEXT_ROOTS=''
add_root() {
  [ -n "$1" ] || return 0
  if [ ! -d "$1" ]; then
    [ -e "$1" ] || { place_why "$1" && note_unread "$1" "$PLACE_WHY"; }
    return 0
  fi
  _ar_p=$(cd "$1" 2>/dev/null && pwd -P) || { note_unread "$1" "the system refused to open it (no right to read it as this user)"; return 0; }
  _ar_a=$1
  [ -L "$1" ] && _ar_a=$_ar_p
  _ar_so=$IFS
  IFS=$NL
  for _ar_r in $SEEN_ROOTS; do
    # the prefix in a name of its own first: bash 5.2 never matches "${x%/}"/* when x is / (dash does), so "/" searched
    # covered nothing under it under bash and a link's program was read twice (whole-green 30 Nov 2026, Rocky 10)
    _ar_q=${_ar_r%/}
    case "$_ar_p/" in "$_ar_q"/*) IFS=$_ar_so; return 0 ;; esac
  done
  IFS=$_ar_so
  SEEN_ROOTS="$SEEN_ROOTS$_ar_p$NL"
  NEXT_ROOTS="$NEXT_ROOTS$_ar_a$NL"
}
# place_why PLACE (one `[ -e ]` cannot see): PLACE_WHY = why. Return 0 when it is a place NOT READ — the system refused to
# look (no right to enter a folder on the way) or another error — and 1 when it simply does not exist. The shell's own
# message for opening it tells which (`: <` opens it to read; it writes nothing).
place_why() {
  _pw_m=$( (: < "$1") 2>&1 )
  case "$_pw_m" in
    *ermission*|*denied*) PLACE_WHY="the system refused to look at it (no right to enter a folder on the way to it as this user)"; return 0 ;;
    # each shell words it its own way: dash "No such file", bash "No such file or directory", busybox "no such file"
    *[Nn]'o such file'*|*[Nn]'ot found'*|*[Nn]'ot a directory'*|*nonexistent*|'') PLACE_WHY='it does not exist'; return 1 ;;
  esac
  PLACE_WHY="could not be read: ${_pw_m##*: }"
  return 0
}
# default_roots PLACE…: the places searched when the person names none — each one unless it is "/" itself (a home of
# "/", as a service account or a container's user has, or a link to /): a search of the whole disk only when the person
# names / (review round 2, p2 #5 and p4 #3); the place left out is named on a note line.
default_roots() {
  for _dr_p in "$@"; do
    [ -n "$_dr_p" ] || continue
    if [ -d "$_dr_p" ] && [ "$(cd "$_dr_p" 2>/dev/null && pwd -P)" = / ]; then note "not searched: $_dr_p (it is /, the whole disk: name / to search all of it)"; continue; fi
    add_root "$_dr_p"
  done
}
# next_root: the next folder to search → ROOT (return 1 when none is left)
next_root() {
  [ -n "$NEXT_ROOTS" ] || return 1
  ROOT=${NEXT_ROOTS%%"$NL"*}
  NEXT_ROOTS=${NEXT_ROOTS#*"$NL"}
  SEARCHED="$SEARCHED${SEARCHED:+, }$ROOT"
  return 0
}
# follow_link LINK: a link a search found (find never follows one). A link to a folder → that folder is searched too
# (add_root: once, by its real place; a link that leads back into a searched folder adds nothing), except a link to "/"
# (the whole disk: named on a note line; the person can name / to search it all); return 1. A link to a file → return 0
# (the caller reads it). A link to nothing → return 1. A link the system will not let this user follow → named. _fl: the
# real place of a linked folder ("" otherwise), for a caller that reads the folder through its link.
follow_link() {
  _fl=''
  if [ -d "$1" ]; then
    _fl=$(cd "$1" 2>/dev/null && pwd -P) || { _fl=''; note_unread "$1" "a link to a folder the system refused to open (no right to read it as this user)"; return 1; }
    if [ "$_fl" = / ]; then note "not followed: $1 (a link to /, the whole disk: name / to search all of it)"; return 1; fi
    # a link into the kernel's own views (busybox's /dev/fd → /proc/<pid>/fd, gone once read): never a place to search
    case "$_fl" in /proc|/proc/*|/sys|/sys/*) note "not followed: $1 (a link into the kernel's own view $_fl: no program or package is installed there)"; return 1 ;; esac
    add_root "$_fl"
    return 1
  fi
  [ -f "$1" ] && return 0
  [ -e "$1" ] && return 1
  _fo_m=$( (: < "$1") 2>&1 )
  case "$_fo_m" in *ermission*|*denied*) note_unread "$1" "a link the system refused to follow (no right to read where it points as this user)" ;; esac
  return 1
}
# read_elsewhere LINK: true when the PROGRAM a link points to lies in a folder this check searches anyway — the walk
# takes any file with an execute bit, so it is read there, once, not again through every link to it (Alpine's /bin holds hundreds of links to the one busybox program; Rocky's
# libraries carry execute bits and links of every version). The link's own target (readlink, where the system has it;
# without it every link is read) in its real folder (`pwd -P`) against the folders listed (SEEN_ROOTS).
read_elsewhere() {
  command -v readlink >/dev/null 2>&1 || return 1
  _re_t=$(readlink "$1" 2>/dev/null) || return 1
  case "$_re_t" in /*) ;; *) _re_t="${1%/*}/$_re_t" ;; esac
  _re_d=$(cd "${_re_t%/*}/" 2>/dev/null && pwd -P) || return 1
  _re_so=$IFS
  IFS=$NL
  for _re_r in $SEEN_ROOTS; do
    _re_q=${_re_r%/}
    case "$_re_d/" in "$_re_q"/*) IFS=$_re_so; return 0 ;; esac
  done
  IFS=$_re_so
  return 1
}
# kernel_place PATH: the kernel's own views of processes and devices, left out of a search of "/" (no file is installed
# there; reading them as this user only gives "permission denied"): true, after a note naming it
kernel_place() {
  case "$1" in
    /proc|/sys) note "not searched: $1 (the kernel's own view of processes and devices: no program or package is installed there)"; return 0 ;;
  esac
  return 1
}

# The semantic-versioning order (semver.org 2.0.0 section 11) in awk, read through the kind's own grammar: sv_allowv
# (a leading "v"), sv_alloweq (a leading "="), sv_build ("any", or "incompatible" for Go), sv_maxnum (the largest number,
# "" = no limit), sv_maxlen. Numbers are compared as digit strings (never as floating point: every comparison is
# forced to text with `x ""`, since awk compares two strings that look like numbers as numbers). The same rule as
# _semver/semver.ts (a test runs both on the same pairs, white space included): ASCII white space around the version,
# and after a leading "=", is taken off first (review round 2, p1 B6). 9 = cannot tell.
AWK_SEMVER='
function sv_num(a, b) { a = a ""; b = b ""; if (length(a) != length(b)) return (length(a) < length(b)) ? -1 : 1; if (a == b) return 0; return (a < b) ? -1 : 1 }
function sv_norm(x,   core, n, p, i, id, b) {
  sub(/^[ \t\n\r\f\v]+/, "", x); sub(/[ \t\n\r\f\v]+$/, "", x)
  if (length(x) == 0 || length(x) > sv_maxlen + 0) return ""
  if (sv_alloweq == 1 && substr(x, 1, 1) == "=") { x = substr(x, 2); sub(/^[ \t\n\r\f\v]+/, "", x) }
  if (sv_allowv == 1 && substr(x, 1, 1) == "v") x = substr(x, 2)
  if (x !~ /^(0|[1-9][0-9]*)[.](0|[1-9][0-9]*)[.](0|[1-9][0-9]*)(-[0-9A-Za-z.-]+)?([+][0-9A-Za-z.-]+)?$/) return ""
  b = ""
  if (index(x, "+")) { b = substr(x, index(x, "+") + 1); x = substr(x, 1, index(x, "+") - 1) }
  if (b != "") {
    n = split(b, p, ".")
    for (i = 1; i <= n; i++) if (p[i] == "") return ""
    if (sv_build == "incompatible" && b != "incompatible") return ""
  }
  core = x; id = ""
  if (index(x, "-")) { core = substr(x, 1, index(x, "-") - 1); id = substr(x, index(x, "-") + 1) }
  if (id != "") {
    n = split(id, p, ".")
    for (i = 1; i <= n; i++) {
      if (p[i] == "") return ""
      if (p[i] ~ /^[0-9]+$/ && p[i] ~ /^0[0-9]/) return ""
    }
  }
  if (sv_maxnum != "") { n = split(core, p, "."); for (i = 1; i <= 3; i++) if (sv_num(p[i], sv_maxnum) > 0) return "" }
  return x
}
function sv_ok(x) { return sv_norm(x) != "" }
function sv_cmp(a, b,   x, y, ca, cb, pa, pb, na, nb, i, c, ia, ib, an, bn, sa, sb) {
  a = sv_norm(a); b = sv_norm(b)
  if (a == "" || b == "") return 9
  ca = a; pa = ""; if (index(a, "-")) { ca = substr(a, 1, index(a, "-") - 1); pa = substr(a, index(a, "-") + 1) }
  cb = b; pb = ""; if (index(b, "-")) { cb = substr(b, 1, index(b, "-") - 1); pb = substr(b, index(b, "-") + 1) }
  split(ca, na, "."); split(cb, nb, ".")
  for (i = 1; i <= 3; i++) { c = sv_num(na[i], nb[i]); if (c) return c }
  if (pa == "" && pb == "") return 0
  if (pa == "") return 1
  if (pb == "") return -1
  x = split(pa, ia, "."); y = split(pb, ib, ".")
  for (i = 1; i <= x || i <= y; i++) {
    if (i > x) return -1
    if (i > y) return 1
    an = (ia[i] ~ /^[0-9]+$/); bn = (ib[i] ~ /^[0-9]+$/)
    if (an && bn) { c = sv_num(ia[i], ib[i]); if (c) return c; continue }
    if (an != bn) return an ? -1 : 1
    sa = ia[i] ""; sb = ib[i] ""
    if (sa != sb) return (sa < sb) ? -1 : 1
  }
  return 0
}
function sv_pre(x) { x = sv_norm(x); sub(/[+].*$/, "", x); return index(x, "-") > 0 }
function sv_branch(x,   p) { x = sv_norm(x); if (x == "") return ""; split(x, p, "."); return p[1] "." p[2] }
'

# AWK_DECIDE reads the affected table on stdin (exact lines first, then ranges: OSV introduced inclusive, fixed exclusive,
# last_affected inclusive; rules for other names are aliases, used only when no rule names this package) and prints ONE
# line for version v: "AFFECTED<TAB><the fix to install>" · "NOT" · "UNSURE<TAB><why>". The fix to install is the
# version-advice rule (packages/kinds/core/advice.ts): the range's own fix, or — when that fix is a pre-release — the
# lowest STABLE fix on the same branch that is newer and outside every range.
AWK_DECIDE='
{ nr++; t[nr] = $1; nm[nr] = $2 ""; a3[nr] = $3 ""; a4[nr] = $4 ""; a5[nr] = $5 ""; nf[nr] = NF; if (nm[nr] == pkg "") ours = 1 }
function inr(x, r,   c, u) {
  u = 0
  if (a3[r] != "" && a3[r] != "0") { c = sv_cmp(x, a3[r]); if (c == 9) u = 1; else if (c < 0) return 0 }
  if (a4[r] != "") { c = sv_cmp(x, a4[r]); if (c == 9) u = 1; else if (c >= 0) return 0 }
  if (a5[r] != "") { c = sv_cmp(x, a5[r]); if (c == 9) u = 1; else if (c > 0) return 0 }
  return u ? 2 : 1
}
function use(r) { return !ours || nm[r] == pkg "" }
function fixof(r,   f, best, s, k, j, ok) {
  f = (t[r] == "range" && a4[r] != "") ? a4[r] : hint
  if (f == "" || !sv_pre(f)) return f
  best = ""
  for (k = 0; k <= nr; k++) {
    s = (k == 0) ? hint : ((t[k] == "range" && use(k)) ? a4[k] : "")
    if (s == "" || !sv_ok(s) || sv_pre(s) || sv_branch(s) != sv_branch(f) || sv_cmp(s, f) != 1) continue
    ok = 1
    for (j = 1; j <= nr; j++) if (t[j] == "range" && use(j) && inr(s, j) != 0) ok = 0
    if (ok && (best == "" || sv_cmp(s, best) < 0)) best = s
  }
  return (best != "") ? best : f
}
END {
  for (r = 1; r <= nr; r++) {
    if (!use(r) || t[r] != "exact" || nf[r] != 3) continue
    if (v "" == a3[r] || sv_cmp(v, a3[r]) == 0) { fx = hint; if (fx == "") { for (k = 1; k <= nr; k++) if (t[k] == "range" && use(k) && a4[k] != "" && index(" " all " ", " " a4[k] " ") == 0) all = all (all == "" ? "" : " ") a4[k]; fx = all; gsub(/ /, " or ", fx) } if (fx == "") fx = "no fixed version yet"; printf "AFFECTED\t%s\n", fx; exit }
  }
  if (!sv_ok(v)) { printf "UNSURE\t%s is not a version this checker can order\n", v; exit }
  unsure = 0
  for (r = 1; r <= nr; r++) {
    if (!use(r) || t[r] != "range" || nf[r] != 5) continue
    h = inr(v, r)
    if (h == 1) { fx = fixof(r); if (fx == "") fx = "no fixed version yet"; printf "AFFECTED\t%s\n", fx; exit }
    if (h == 2) unsure = 1
  }
  if (unsure) { printf "UNSURE\t%s cannot be placed against the affected ranges\n", v; exit }
  print "NOT"
}
'

# AWK_JSON: a whole JSON document (RFC 8259), read and CHECKED — every string decoded (\" \\ \/ \b \f \n \r \t \uXXXX; an
# ESCAPE of a character that cannot be one of a package's or a version's characters — a control character, a backslash,
# anything past ASCII — becomes byte 127, so it never equals one; raw bytes past ASCII are kept as they are: no package
# name or version this checker compares holds one, so they never equal one either — review round 2, p4 #8), every
# structure closed, nothing after the end. jparse(TEXT) calls the
# reader's own jopen(DEPTH, "o"|"a"), jclose(DEPTH, TYPE), jkey(DEPTH, KEY) and jval(DEPTH, KIND, VALUE) (KIND: s string,
# n number, b true/false, z null) as it goes; jk[d] is the current key at depth d, ji[d] the current index, jt[d] the
# container type ("o" / "a"); the top object is depth 1. jbad = why the text is not a whole JSON document ("" when it is).
# How: escaped backslashes and quotes become bytes 1 and 2, then the text splits on its quotes — every other piece is a
# string — so each byte is looked at a few times only, on every awk (busybox's substr counts the string each call).
AWK_JSON='
function jerr(w) { if (jbad == "") jbad = w }
function jhex(h,   i, n, c) { if (length(h) != 4) return -1; n = 0; h = tolower(h); for (i = 1; i <= 4; i++) { c = index("0123456789abcdef", substr(h, i, 1)); if (!c) return -1; n = n * 16 + c - 1 } return n }
function jdec(x,   o, i, c, n) {
  o = ""
  while ((i = index(x, "\\")) > 0) {
    o = o substr(x, 1, i - 1); c = substr(x, i + 1, 1); x = substr(x, i + 2)
    if (c == "/") o = o "/"
    else if (c == "b" || c == "f" || c == "n" || c == "r" || c == "t") o = o "\177"
    else if (c == "u") { n = jhex(substr(x, 1, 4)); if (n < 0) { jerr("a \\u escape that is not four hex digits"); return "" } x = substr(x, 5); o = o ((n >= 32 && n < 127) ? sprintf("%c", n) : "\177") }
    else { jerr("an escape JSON does not have: \\" c); return "" }
  }
  o = o x
  gsub(/\001/, "\177", o); gsub(/\002/, "\"", o)
  return o
}
function jpush(t) { jd++; jt[jd] = t; ji[jd] = 0; jk[jd] = ""; jst = (t == "o") ? "k" : "V"; jopen(jd, t) }
function jafter() { if (jd == 0) { jdone = 1; jst = "end" } else jst = "a" }
function jtok(k, v) {
  if (jbad != "") return
  if (jst == "end") { jerr("more text after the end of the document"); return }
  if (k == ":") { if (jst != ":") jerr("a : out of place"); else jst = "v"; return }
  if (k == ",") { if (jst != "a") { jerr("a , out of place"); return } if (jt[jd] == "o") jst = "K"; else { ji[jd]++; jst = "v" } return }
  if (k == "}" || k == "]") {
    if ((k == "}" && (jt[jd] != "o" || (jst != "k" && jst != "a"))) || (k == "]" && (jt[jd] != "a" || (jst != "V" && jst != "a")))) { jerr("a " k " out of place"); return }
    jclose(jd, jt[jd]); jd--; jafter(); return
  }
  if (jst == "k" || jst == "K") { if (k != "s") { jerr("a key that is not a string"); return } jk[jd] = v; jst = ":"; jkey(jd, v); return }
  if (jst != "v" && jst != "V") { jerr("a value out of place"); return }
  if (k == "{") { jpush("o"); return }
  if (k == "[") { jpush("a"); return }
  jval(jd, k, v); jafter()
}
function jparse(s,   n, p, i, q, m, k, c, t) {
  jd = 0; jst = "v"; jdone = 0; jbad = ""
  if (s ~ /[\001-\010\013\014\016-\037]/) { jerr("a control character JSON does not allow"); return }
  gsub(/\\\\/, "\001", s); gsub(/\\"/, "\002", s)
  n = split(s, p, "\"")
  if (n % 2 == 0) { jerr("a string that never ends (cut short?)"); return }
  for (i = 1; i <= n && jbad == ""; i++) {
    if (i % 2 == 0) { if (p[i] ~ /[\t\n\r]/) jerr("a raw tab or line break inside a string"); else jtok("s", jdec(p[i])); continue }
    q = p[i]; m = length(q); k = 1
    while (k <= m && jbad == "") {
      c = substr(q, k, 1)
      if (c == " " || c == "\t" || c == "\n" || c == "\r") { k++; continue }
      if (index("{}[]:,", c)) { jtok(c, ""); k++; continue }
      t = ""
      while (k <= m && index("{}[]:, \t\n\r", substr(q, k, 1)) == 0) { t = t substr(q, k, 1); k++ }
      if (t ~ /^-?(0|[1-9][0-9]*)([.][0-9]+)?([eE][+-]?[0-9]+)?$/) jtok("n", t)
      else if (t == "true" || t == "false") jtok("b", t)
      else if (t == "null") jtok("z", t)
      else jerr("text that is not JSON: " substr(t, 1, 40))
    }
  }
  if (jbad == "" && !jdone) jerr(jd > 0 ? "the text ends before its last { or [ is closed (cut short?)" : "no JSON value in it (empty?)")
}
'

# judge VERSION WHERE [distro]: decide one install and keep it for the report. A copy the system's distribution
# installed may carry the distribution's own fix (it backports fixes without changing the upstream number): when its
# number is affected the answer for it is "could not tell", never "at risk" (research 04, angle B).
judge() {
  timed_awk "$TABLE" "$AWK_SEMVER$AWK_DECIDE" -F "$TAB" -v v="$1" -v pkg="$PKG" -v hint="$FIXED_HINT" -v sv_allowv="$SV_ALLOWV" -v sv_alloweq="$SV_ALLOWEQ" -v sv_build="$SV_BUILD" -v sv_maxnum="$SV_MAXNUM" -v sv_maxlen="$SV_MAXLEN"
  _ju_d=$BODY
  [ -n "$ENDED" ] && _ju_d=''
  case "$_ju_d" in
    AFFECTED*)
      if [ "${3:-}" = distro ]; then note_found unsure "$1" "$2" "installed by the system's distribution, which may carry its own fix: check the distribution's notice for $PKG"
      else note_found bad "$1" "$2" "${_ju_d#AFFECTED$TAB}"; fi ;;
    NOT) note_found ok "$1" "$2" "" ;;
    UNSURE*) note_found unsure "$1" "$2" "${_ju_d#UNSURE$TAB}" ;;
    *) note_found unsure "$1" "$2" "the checker could not read its own table${ENDED:+ ($ENDED)}" ;;
  esac
}
unsure_install() { note_found unsure "$1" "$2" "$3"; }

# finish NONE_WORD NONE_TEXT: the report and the ONE last line (the contract's verdict line and exit code).
finish() {
  printf '%s\n' "bug-patcher look-only check — $BUG ($PKG)"
  [ -n "$SEARCHED" ] && printf 'searched: %s\n' "$SEARCHED"
  [ -n "$NOTES" ] && printf '%s' "$NOTES"
  _fi_so=$IFS
  IFS=$NL
  _fi_list=''
  for _fi_u in $UNREAD; do _fi_list="$_fi_list${_fi_list:+, }${_fi_u%%$TAB*}"; done
  [ -n "$_fi_list" ] && printf 'could not check: %s\n' "$_fi_list"
  _fi_nb=0; _fi_no=0; _fi_nu=0; _fi_first=''; _fi_fix=''; _fi_okv=''
  for _fi_f in $FOUND; do
    _fi_k=${_fi_f%%$TAB*}; _fi_r=${_fi_f#*$TAB}; _fi_v=${_fi_r%%$TAB*}; _fi_r=${_fi_r#*$TAB}; _fi_w=${_fi_r%%$TAB*}; _fi_x=${_fi_r#*$TAB}
    case "$_fi_k" in
      bad) _fi_nb=$((_fi_nb + 1)); [ -n "$_fi_first" ] || { _fi_first=$_fi_v; _fi_fix=$_fi_x; }; printf '❌ AT RISK   %s %s in %s → update to %s\n' "$PKG" "$_fi_v" "$_fi_w" "$_fi_x" ;;
      ok) _fi_no=$((_fi_no + 1)); [ -n "$_fi_okv" ] || _fi_okv=$_fi_v; printf '✅ not at risk  %s %s in %s → no known bug in this version\n' "$PKG" "$_fi_v" "$_fi_w" ;;
      *) _fi_nu=$((_fi_nu + 1)); printf '❓ could not tell  %s %s in %s → %s\n' "$PKG" "$_fi_v" "$_fi_w" "$_fi_x" ;;
    esac
  done
  _fi_nr=0
  for _fi_u in $UNREAD; do _fi_nr=$((_fi_nr + 1)); printf '❓ could not tell  %s → not checked: %s\n' "${_fi_u%%$TAB*}" "${_fi_u#*$TAB}"; done
  IFS=$_fi_so
  _fi_all=$((_fi_nb + _fi_no + _fi_nu))
  if [ "$_fi_nb" -gt 0 ]; then
    printf 'Result: AT RISK — %s of %s installs\n' "$_fi_nb" "$_fi_all"
    printf '❌ AT RISK %s %s — fixed in %s\n' "$PKG" "$_fi_first" "$_fi_fix"
    exit 1
  fi
  if [ "$_fi_nu" -gt 0 ] || [ "$_fi_nr" -gt 0 ]; then
    _fi_why=''
    [ "$_fi_nu" -gt 0 ] && _fi_why="$_fi_nu install(s) of $PKG need a look by hand"
    [ "$_fi_nr" -gt 0 ] && _fi_why="$_fi_why${_fi_why:+; }$_fi_nr place(s) could not be checked (see \"could not check:\" above)"
    printf 'Result: COULD NOT TELL — %s\n' "$_fi_why"
    printf '❓ COULD NOT TELL %s\n' "$_fi_why"
    exit 2
  fi
  if [ "$_fi_no" -gt 0 ]; then
    printf 'Result: NOT AT RISK — every install of %s is a version with no known bug\n' "$PKG"
    printf '✅ NOT AT RISK %s %s\n' "$PKG" "$_fi_okv"
    exit 0
  fi
  printf 'Result: NOT AT RISK — %s is %s here\n' "$PKG" "$2"
  printf '✅ NOT AT RISK %s %s\n' "$PKG" "$1"
  exit 0
}
# ==== END the shared checker library ====

# ---- the arguments: [--seconds N] [place …]
while [ "$#" -gt 0 ]; do
  case "$1" in
    --seconds)
      case "${2:-}" in ''|*[!0-9]*) printf '%s\n' '❓ COULD NOT TELL --seconds needs a whole number of seconds'; exit 2 ;; esac
      STEP_SECONDS=$2
      shift 2 ;;
    --) shift; break ;;
    -*) printf '❓ COULD NOT TELL unknown option %s (run it as: sh -s -- [--seconds N] [place …])\n' "$1"; exit 2 ;;
    *) break ;;
  esac
done
for _tool in awk find grep; do
  command -v "$_tool" >/dev/null 2>&1 || { printf '❓ COULD NOT TELL this system has no %s\n' "$_tool"; exit 2; }
done

# ---- npm: every installed copy of the package
# The top-level "name" and "version" of a package.json, read with the library's whole-document JSON reader (AWK_JSON):
# escapes decoded ("left-pad" IS left-pad), "NV<TAB>name<TAB>version" — or "BAD<TAB>why" for a file that is not a
# whole JSON object (cut short, not JSON), names its name or version twice, or gives one that is not a string: such a
# file is named as unread ("could not tell"), never read as another package.
AWK_PKGJSON='
function jopen(d, t) { if (d == 1 && t != "o") notobj = 1; if (d == 2 && jk[1] == "name") nmt = "x"; if (d == 2 && jk[1] == "version") vrt = "x" }
function jclose(d, t) {}
function jkey(d, k) { if (d == 1 && (k == "name" || k == "version")) { if (k in seen) dup = k; seen[k] = 1 } }
function jval(d, t, v) { if (d == 0) notobj = 1; if (d != 1) return; if (jk[1] == "name") { nm = v; nmt = t } else if (jk[1] == "version") { vr = v; vrt = t } }
{ s = s $0 "\n" }
END {
  jparse(s); w = jbad
  if (w == "" && notobj) w = "it is not a JSON object"
  if (w == "" && dup != "") w = "it names its " dup " more than once"
  if (w == "" && nmt != "" && nmt != "s") w = "its name is not a string"
  if (w == "" && vrt != "" && vrt != "s") w = "its version is not a string"
  if (w != "") printf "BAD\t%s\n", w; else printf "NV\t%s\t%s\n", nm, vr
  print "END"
}'
# read_pkgjson FILE → RP_NAME, RP_VER (return 0), or FILE named as unread with why (return 1)
read_pkgjson() {
  if [ ! -r "$1" ]; then note_unread "$1" "the system refused to open it (no right to read it as this user)"; return 1; fi
  ended "$(timed "$STEP_SECONDS" awk "$AWK_JSON$AWK_PKGJSON" "$1")"
  if [ -n "$ENDED" ]; then note_unread "$1" "$(why_ended "$ENDED")"; return 1; fi
  case "$BODY" in
    NV"$TAB"*"$NL"END) _rp=${BODY%"$NL"END}; _rp=${_rp#NV$TAB}; RP_NAME=${_rp%%$TAB*}; RP_VER=${_rp#*$TAB}; return 0 ;;
    BAD"$TAB"*"$NL"END) _rp=${BODY%"$NL"END}; note_unread "$1" "could not be read: ${_rp#BAD$TAB}"; return 1 ;;
  esac
  note_unread "$1" "could not be read (its reader did not reach the end)"
  return 1
}
# read_alias FILE: a package.json under node_modules/<another name>/ that names this package — an npm alias
# ("x": "npm:PKG@…", common in real trees: string-width-cjs, strip-ansi-cjs …) installs PKG in node_modules/x and its
# package.json still names PKG. Kept only when its own top-level "name" is PKG and its folder sits right under a
# node_modules folder (node_modules/x or node_modules/@scope/x); a package that only depends on PKG is not this package.
read_alias() {
  _dir=${1%/package.json}
  _as=${_dir##*/node_modules/}
  case "$_as" in @*/*/*|[!@]*/*) return 0 ;; esac
  read_pkgjson "$1" || return 0
  [ "$RP_NAME" = "$PKG" ] || return 0
  if [ -z "$RP_VER" ]; then unsure_install "(no version)" "$_dir (installed under the name $_as)" "its package.json names no version"; return; fi
  judge "$RP_VER" "$_dir (installed under the name $_as)"
}
read_package() {
  read_pkgjson "$1" || return 0
  _dir=${1%/package.json}
  if [ -n "$RP_NAME" ] && [ "$RP_NAME" != "$PKG" ]; then note "not $PKG: $_dir holds the package $RP_NAME installed under that name"; return; fi
  if [ -z "$RP_VER" ]; then unsure_install "(no version)" "$_dir" "its package.json names no version"; return; fi
  case "$_dir" in
    /usr/share/nodejs/*|/usr/lib/nodejs/*|/usr/lib/*-linux-gnu*/nodejs/*) judge "$RP_VER" "$_dir" distro ;;
    *) judge "$RP_VER" "$_dir" ;;
  esac
}

if [ "$#" -gt 0 ]; then
  for _a in "$@"; do
    case "$_a" in /*) _p=$_a ;; *) _p="$PWD/$_a" ;; esac
    if [ ! -e "$_p" ]; then place_why "$_p"; note_unread "$_p" "$PLACE_WHY"; continue; fi
    case "$_p" in */package.json) read_package "$_p"; SEARCHED="$SEARCHED${SEARCHED:+, }$_p"; continue ;; esac
    if [ -d "$_p" ]; then add_root "$_p"; else note_unread "$_p" "not a folder or a package.json"; fi
  done
else
  # Debian's arch-dependent Node modules: /usr/lib/<multiarch triplet>/nodejs (review round 2, p4 #5); the glob is
  # expanded here only (the script runs with set -f)
  set +f
  _tri=''
  for _x in /usr/lib/*-linux-gnu*/nodejs; do [ -d "$_x" ] && _tri="$_tri $_x"; done
  set -f
  # shellcheck disable=SC2086
  default_roots "${HOME:-}" /opt /srv /var/www /app /usr/src /usr/local/lib/node_modules /usr/lib/node_modules /usr/share/nodejs /usr/lib/nodejs $_tri
fi
# The alias search keeps a package.json for reading when it holds the package's quoted name, or any \u or \/ escape (a
# JSON string can spell the name with them: "left-pad", "@scope\/name"; the reader decodes them): grep -F with
# these three patterns, one per line, inside find (no shell loop over every package.json of a big tree).
ALIAS_PATS="\"$PKG\"$NL\\u$NL\\/"
_o=$IFS
while next_root; do
  _root=$ROOT
  IFS=$NL
  # find follows no link: it prints each one, and follow_link searches a linked folder where it points (once) and gives
  # back a linked file, read like any other; "/" is searched without the kernel's /proc and /sys
  _out=$(timed "$STEP_SECONDS" find "$_root" \( -path /proc -o -path /sys \) -type d -prune -print -o -type l -print -o -type f \( -path "*/node_modules/$PKG/package.json" -o -path "*/nodejs/$PKG/package.json" -o -name .pnp.cjs -o -name .pnp.js \) -print)
  scan_lines "$_out" "$_root"
  for _f in $PATHS; do
    case "$_f" in /*) ;; *) continue ;; esac
    kernel_place "$_f" && continue
    if [ -L "$_f" ] && ! follow_link "$_f"; then
      # a linked package folder (npm link, a workspace, a file: dependency): its real folder is searched too, but a real
      # folder not itself at node_modules/<name> is matched by neither search — so it is read here, through its link
      case "$_fl" in */node_modules/*|'') continue ;; esac
      case "$_f" in
        */node_modules/"$PKG") [ -f "$_f/package.json" ] && read_package "$_f/package.json" ;;
        */node_modules/*) [ -f "$_f/package.json" ] && read_alias "$_f/package.json" ;;
      esac
      continue
    fi
    case "$_f" in
      */.pnp.cjs|*/.pnp.js) note_unread "${_f%/*}" "a Yarn Plug'n'Play project: its packages are inside zip files this checker cannot open (run there: yarn why $PKG)" ;;
      */node_modules/"$PKG"/package.json|*/nodejs/"$PKG"/package.json) read_package "$_f" ;;
      */node_modules/*/package.json) [ -L "$_f" ] && read_alias "$_f" ;;
    esac
  done
  # installs under another name (npm aliases): every other package.json under a node_modules folder that may name the
  # package, filtered by grep inside find; then read_alias
  _out=$(timed "$STEP_SECONDS" find "$_root" \( -path /proc -o -path /sys \) -type d -prune -o -path '*/node_modules/*/package.json' -type f ! -path "*/node_modules/$PKG/package.json" -exec sh -c "$BATCH_GREP" sh -F "$ALIAS_PATS" "$STEP_SECONDS" "$_root" {} +)
  scan_lines "$_out" "$_root"
  for _f in $PATHS; do case "$_f" in /*) read_alias "$_f" ;; esac; done
  IFS=$_o
done
finish not-installed "not installed"
