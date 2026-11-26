#!/usr/bin/env bash
# Run the shlibs unit tests in every configured shell.
#
#   test/run.sh [-o] [-s "SHELLS"] [-j JOBS] [-p SCALE] [-P] [-v] [-x] [-l] [-X SELECTOR]... [SELECTOR...]
#   test/run.sh -b [-o] [-s "SHELLS"] [-j JOBS] [-X LIBRARY]... [LIBRARY...]
#
#   SELECTOR   a library (cmd), a module (data.map) or one function (data.map.get); default:
#              everything
#   -X SELECTOR  leave out what SELECTOR matches (the same forms); may be repeated, e.g.
#              test/run.sh -s bash -X shlibs.export -X cmd.  A SELECTOR that matches no test
#              file is an error, as it is without -X
#   Options may come before or after the selectors; after -- every word is a selector.
#   -b         run the benchmarks in test/bench/<library>.bench.sh instead of the
#              unit tests, and show their figures (implies -v)
#   -s SHELLS  shells to use, e.g. "zsh bash" (default: all in test/shells.conf)
#   -j JOBS    run up to JOBS test files at once, across all shells (default: the number
#              of CPUs, or $TEST_JOBS; 1 with -b so benchmarks run alone).  Results are
#              still printed in order, as soon as each file and the ones before it finish
#   -p SCALE   multiply every performance budget by SCALE (default 1, or
#              $TEST_PERF_SCALE): 4 on a slow machine, 0 skips performance tests
#   -P         do not run the performance tests (test_perf*) at all; they are reported as
#              skipped (faster than -p 0, which still runs each test's setup)
#   -v         list every test, not just failures, with measured performance
#   -x         also list expected failures (xfail) and skips with their reasons
#   -l         list the test files that would run, then exit
#   -o         first stop the test processes an earlier run left behind (test/orphans.sh -k), and
#              do not run when one cannot be stopped.  Only when nothing else is testing: another
#              agent's harness started without run.sh, or a run of yours still wanted, would be
#              stopped too.  Without -o, run.sh touches no process but its own
#
# Tests live in test/unit/<library>/[<package>/...]<function>.test.sh, benchmarks in test/bench;
# see "Testing" in AGENTS.md.
# Exit status: 0 when nothing failed (expected failures do not count), 1 otherwise.
# Written for bash 3.2+ so it runs under the system bash.

ROOT=$(cd "$(dirname "$0")/.." && pwd) || exit 1
cd "$ROOT" || exit 1

VERBOSE=0 SHOWX=0 LIST=0 BENCH=0 ORPHANS=0 WANT_SHELLS="" EXCLUDE=()
PERF_SCALE=${TEST_PERF_SCALE:-1} NO_PERF=0 JOBS=${TEST_JOBS:-}
# Options may come before or after the selectors (test/run.sh crypto -X crypto.x509): getopts stops at
# the first selector, so each one is set aside and getopts starts again on what follows.  After `--`
# everything is a selector.
SELECTORS=()
while [ $# -gt 0 ]; do
  OPTIND=1
  while getopts "s:j:p:PbvxloX:h" opt; do
    case $opt in
        s) WANT_SHELLS=$OPTARG ;;
        X) EXCLUDE+=("$OPTARG") ;;
        j) JOBS=$OPTARG ;;
        p) PERF_SCALE=$OPTARG ;;
        P) NO_PERF=1 ;;
        b) BENCH=1 VERBOSE=1 ;;
        v) VERBOSE=1 ;;
        x) SHOWX=1 ;;
        l) LIST=1 ;;
        o) ORPHANS=1 ;;
        *) sed -n '2,/^$/p' "$0" | sed 's/^# \{0,1\}//'; exit 2 ;;
    esac
  done
  shift $((OPTIND - 1))
  case ${1-} in
    --) shift; SELECTORS+=("$@"); break ;;
    '') [ $# -eq 0 ] && break; SELECTORS+=("$1"); shift ;;
    *) SELECTORS+=("$1"); shift ;;
  esac
done
set -- ${SELECTORS[@]+"${SELECTORS[@]}"}
case $PERF_SCALE in
    ''|*[!0-9.]*|*.*.*) echo "-p: SCALE must be a number, got '$PERF_SCALE'" >&2; exit 2 ;;
esac
if [ -z "$JOBS" ]; then
    if [ "$BENCH" -eq 1 ]; then JOBS=1; else
        JOBS=$(getconf _NPROCESSORS_ONLN 2>/dev/null || sysctl -n hw.ncpu 2>/dev/null || nproc 2>/dev/null || echo 1)
    fi
fi
case $JOBS in
    ''|*[!0-9]*|0) echo "-j: JOBS must be a positive integer, got '$JOBS'" >&2; exit 2 ;;
esac

if [ -t 1 ]; then
    RED=$'\033[31m' GREEN=$'\033[32m' YELLOW=$'\033[33m' DIM=$'\033[2m' OFF=$'\033[0m'
else
    RED= GREEN= YELLOW= DIM= OFF=
fi

# ---- which test files ------------------------------------------------------
# unit_files DIR: every test file under DIR, at any depth, sorted, in UNIT_FILES
unit_files() {
    local f
    UNIT_FILES=()
    while IFS= read -r f; do UNIT_FILES+=("$f"); done < <(find "$1" -name '*.test.sh' -type f | LC_ALL=C sort)
}

# select_files SELECTOR: the files it names, in MATCHED (status 1 when there are none)
select_files() {
    local sel=$1 path f
    local -a matches
    MATCHED=()
    if [ "$BENCH" -eq 1 ]; then
        case $sel in */*) matches=("$sel") ;; *) matches=("test/bench/$sel.bench.sh") ;; esac
    else
        # dots are directories, as in lib/: net.http.url.parse is test/unit/net/http/url/parse.test.sh,
        # and a directory (net.http) selects every test file under it, at any depth
        path=test/unit/${sel//.//}
        if [ -d "$path" ]; then
            unit_files "$path"; matches=("${UNIT_FILES[@]}")
        else
            matches=("$path.test.sh")
        fi
    fi
    for f in "${matches[@]}"; do [ -f "$f" ] && MATCHED+=("$f"); done
    [ "${#MATCHED[@]}" -gt 0 ]
}

FILES=()
if [ $# -eq 0 ]; then
    if [ "$BENCH" -eq 1 ]; then
        for f in test/bench/*.bench.sh; do [ -f "$f" ] && FILES+=("$f"); done
    else
        unit_files test/unit; FILES=("${UNIT_FILES[@]}")
    fi
else
    for sel in "$@"; do
        if ! select_files "$sel"; then
            if [ "$BENCH" -eq 1 ]; then echo "no benchmark for '$sel' (test/bench/$sel.bench.sh)" >&2
            else echo "no tests match '$sel'" >&2; fi
            exit 2
        fi
        FILES+=("${MATCHED[@]}")
    done
fi

# -X: drop what each excluded selector matches
if [ "${#EXCLUDE[@]}" -gt 0 ]; then
    DROP=" "
    for sel in "${EXCLUDE[@]}"; do
        select_files "$sel" || { echo "-X: no tests match '$sel'" >&2; exit 2; }
        for f in "${MATCHED[@]}"; do DROP="$DROP$f "; done
    done
    KEEP=()
    for f in "${FILES[@]}"; do
        case $DROP in *" $f "*) ;; *) KEEP+=("$f") ;; esac
    done
    FILES=("${KEEP[@]}")
fi

if [ "$LIST" -eq 1 ]; then printf '%s\n' "${FILES[@]}"; exit 0; fi
[ "${#FILES[@]}" -gt 0 ] || { echo "no test files found" >&2; exit 2; }

# ---- which shells ----------------------------------------------------------
SHELL_NAMES=() SHELL_CMDS=()
while read -r name cmd _rest; do
    case $name in ''|'#'*) continue ;; esac
    if [ -n "$WANT_SHELLS" ]; then
        case " $WANT_SHELLS " in *" $name "*) ;; *) continue ;; esac
    fi
    if command -v "$cmd" >/dev/null 2>&1; then
        SHELL_NAMES+=("$name"); SHELL_CMDS+=("$(command -v "$cmd")")
    else
        echo "${DIM}skipping $name: $cmd not found${OFF}"
    fi
done < test/shells.conf
[ "${#SHELL_NAMES[@]}" -gt 0 ] || { echo "no shells available" >&2; exit 2; }

# ---- orphans of earlier runs (-o) ------------------------------------------
# Servers, harnesses and connection helpers that an earlier run left behind (a test that exited or
# crashed before its teardown, a run that was killed) hold ports and pile up.  Stopping them is a
# deliberate step, never automatic: other runs (other agents) may be testing at the same time.
if [ "$ORPHANS" -eq 1 ]; then
    "$ROOT/test/orphans.sh" -k -q || { echo "test/run.sh: orphan test processes could not be stopped; not running" >&2; exit 2; }
fi

# ---- run -------------------------------------------------------------------
TMP=$(mktemp -d "${TMPDIR:-/tmp}/shlibs-run.XXXXXX") || exit 1
trap 'kill $(jobs -p) 2>/dev/null; rm -rf "$TMP"' EXIT
trap 'exit 130' INT TERM
TOTAL_FAIL=0
SUMMARY=()

# ---- job pool --------------------------------------------------------------
# Every (shell, file) pair is a job, numbered k = shell * NFILES + file, so the jobs are in
# the order results are printed.  Up to JOBS run at once; each writes $TMP/k.out and
# $TMP/k.err, then its number to the fifo on fd 3.  collect K reads finished numbers off the
# fifo (starting new jobs as slots free up) until job K is done.  Written for bash 3.2: no
# wait -n, so completions come through the fifo.
NFILES=${#FILES[@]}
NJOBS=$((NFILES * ${#SHELL_NAMES[@]}))
mkfifo "$TMP/done" || exit 1
exec 3<>"$TMP/done"
NEXT=0 RUNNING=0 DONE=()
# run_file SHELL_INDEX FILE OUT ERR [ONLY]: run one test file through the harness (ONLY: just
# these tests, space separated)
run_file() {
    TEST_SHELL=${SHELL_NAMES[$1]} TEST_SHELL_CMD=${SHELL_CMDS[$1]} TEST_PERF_SCALE=$PERF_SCALE \
        TEST_NO_PERF=$NO_PERF TEST_ONLY=${5:-} "${SHELL_CMDS[$1]}" test/framework/harness.sh "$ROOT/$2" \
        > "$3" 2> "$4" < /dev/null 3>&-
}
launch() {
    __k=$NEXT
    NEXT=$((NEXT + 1)) RUNNING=$((RUNNING + 1))
    { run_file $((__k / NFILES)) "${FILES[$((__k % NFILES))]}" "$TMP/$__k.out" "$TMP/$__k.err"
      echo "$__k" >&3; } &
}
reap() {  # wait for one running job to finish
    read -r __d <&3 || { echo "test/run.sh: lost track of running jobs" >&2; exit 1; }
    DONE[$__d]=1 RUNNING=$((RUNNING - 1))
}
fill() { while [ "$RUNNING" -lt "$JOBS" ] && [ "$NEXT" -lt "$NJOBS" ]; do launch; done; }
collect() { while [ -z "${DONE[$1]}" ]; do reap; fill; done; }   # until job $1 is done
drain() { while [ "$RUNNING" -gt 0 ]; do reap; done; }           # until nothing runs
fill

i=0
while [ "$i" -lt "${#SHELL_NAMES[@]}" ]; do
    sname=${SHELL_NAMES[$i]} scmd=${SHELL_CMDS[$i]}
    i=$((i + 1))
    pass=0 fail=0 xfail=0 xpass=0 skip=0 version=""
    : > "$TMP/xlist"
    header_done=0
    # header: print "== shell (version) ==" once, before this shell's first result line.  The
    # version comes from the first test file's @@ INFO line, so results are printed as each file
    # finishes rather than after the whole shell.
    header() {
        [ "$header_done" -eq 1 ] && return 0
        header_done=1
        echo
        echo "== $sname ($version) =="
    }

    # flush: count and print the result collected in status/name/detail
    flush() {
        [ -n "$status" ] || return 0
        if [ "$rerunning" -eq 1 ]; then
            detail="$detail  (rerun alone: it failed while other test files ran in parallel)"$'\n'
        elif [ "$status" = FAIL ] && [ "$JOBS" -gt 1 ]; then
            case $name in test_perf*) RERUN="$RERUN $name"; status=""; return 0 ;; esac
        fi
        case $status in
            PASS)  pass=$((pass + 1)); [ "$VERBOSE" -eq 1 ] && { header; echo "  ${GREEN}PASS${OFF}  $label $name"; printf '%s' "$detail"; } ;;
            FAIL)  fail=$((fail + 1)); header; echo "${RED}FAIL${OFF} $label $name"; printf '%s' "$detail" ;;
            XFAIL) xfail=$((xfail + 1)); [ "$VERBOSE" -eq 1 ] && { header; echo "  ${YELLOW}XFAIL${OFF} $label $name"; }
                   printf 'XFAIL %s %s\n%s' "$label" "$name" "$detail" >> "$TMP/xlist" ;;
            XPASS) xpass=$((xpass + 1)); [ "$VERBOSE" -eq 1 ] && { header; echo "  ${YELLOW}XPASS${OFF} $label $name"; }
                   printf 'XPASS %s %s (passes now, remove xfail_on)\n%s' "$label" "$name" "$detail" >> "$TMP/xlist" ;;
            SKIP)  skip=$((skip + 1)); [ "$VERBOSE" -eq 1 ] && { header; echo "  ${DIM}SKIP${OFF}  $label $name"; }
                   printf 'SKIP  %s %s\n%s' "$label" "$name" "$detail" >> "$TMP/xlist" ;;
        esac
        status=""
    }
    # report: count and print the results of one test file, $TMP/out and $TMP/err
    report() {
        status="" name="" detail=""
        while IFS= read -r line; do
            case $line in
                '@@ INFO '*) [ -z "$version" ] && version=${line#@@ INFO } ;;
                '@@ END')    flush ;;
                '@@ '*)      flush; rest=${line#@@ }; status=${rest%% *}; name=${rest#* }; detail="" ;;
                *)           [ -n "$status" ] && detail="$detail$line"$'\n' ;;
            esac
        done < "$TMP/out"
        flush

        if ! grep -q '^@@ END' "$TMP/out"; then
            fail=$((fail + 1))
            header
            echo "${RED}FAIL${OFF} $label  (test file did not run to completion)"
            head -n 6 "$TMP/err" | sed 's/^/    /'
            grep -v '^@@' "$TMP/out" | head -n 4 | sed 's/^/    /'
        fi
    }

    fidx=0
    for file in "${FILES[@]}"; do
        label=${file#test/unit/}; label=${label#test/}
        label=${label%.test.sh}; label=${label%.bench.sh}; label=${label//\//.}
        k=$(( (i - 1) * NFILES + fidx )); fidx=$((fidx + 1))
        collect "$k"
        mv -f "$TMP/$k.out" "$TMP/out"; mv -f "$TMP/$k.err" "$TMP/err"

        # A performance test that fails while other files run in parallel is not counted yet: it
        # is rerun with nothing else running, and that result is the one reported.
        RERUN="" rerunning=0
        report
        if [ -n "$RERUN" ]; then
            drain
            rerunning=1
            run_file $((i - 1)) "$file" "$TMP/out" "$TMP/err" "${RERUN# }"
            report
            fill
        fi
    done

    header   # a shell with no result lines (no -v, nothing failed) still gets its header
    if [ "$SHOWX" -eq 1 ] && [ -s "$TMP/xlist" ]; then
        echo "${DIM}-- expected failures, unexpected passes and skips --${OFF}"
        cat "$TMP/xlist"
    fi
    line="$sname: $pass passed, $fail failed"
    [ "$xfail" -gt 0 ] && line="$line, $xfail expected failures"
    [ "$xpass" -gt 0 ] && line="$line, $xpass unexpected passes"
    [ "$skip"  -gt 0 ] && line="$line, $skip skipped"
    SUMMARY+=("$line")
    TOTAL_FAIL=$((TOTAL_FAIL + fail))
done

echo
echo "== summary =="
for l in "${SUMMARY[@]}"; do echo "$l"; done
[ "$SHOWX" -eq 0 ] && echo "${DIM}(run with -x to list expected failures and skips)${OFF}"
[ "$TOTAL_FAIL" -eq 0 ]
