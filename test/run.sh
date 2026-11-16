#!/usr/bin/env bash
# Run the shlibs unit tests in every configured shell.
#
#   test/run.sh [-s "SHELLS"] [-p SCALE] [-P] [-v] [-x] [-l] [SELECTOR...]
#   test/run.sh -b [-s "SHELLS"] [LIBRARY...]
#
#   SELECTOR   a module (map) or one function (data.map.get); default: everything
#   -b         run the benchmarks in test/bench/<library>.bench.sh instead of the
#              unit tests, and show their figures (implies -v)
#   -s SHELLS  shells to use, e.g. "zsh bash" (default: all in test/shells.conf)
#   -p SCALE   multiply every performance budget by SCALE (default 1, or
#              $TEST_PERF_SCALE): 4 on a slow machine, 0 skips performance tests
#   -P         do not run the performance tests (test_perf*) at all; they are reported as
#              skipped (faster than -p 0, which still runs each test's setup)
#   -v         list every test, not just failures, with measured performance
#   -x         also list expected failures (xfail) and skips with their reasons
#   -l         list the test files that would run, then exit
#
# Tests live in test/unit/<module>/<function>.test.sh, benchmarks in test/bench;
# see "Testing" in AGENTS.md.
# Exit status: 0 when nothing failed (expected failures do not count), 1 otherwise.
# Written for bash 3.2+ so it runs under the system bash.

ROOT=$(cd "$(dirname "$0")/.." && pwd) || exit 1
cd "$ROOT" || exit 1

VERBOSE=0 SHOWX=0 LIST=0 BENCH=0 WANT_SHELLS=""
PERF_SCALE=${TEST_PERF_SCALE:-1} NO_PERF=0
while getopts "s:p:Pbvxlh" opt; do
    case $opt in
        s) WANT_SHELLS=$OPTARG ;;
        p) PERF_SCALE=$OPTARG ;;
        P) NO_PERF=1 ;;
        b) BENCH=1 VERBOSE=1 ;;
        v) VERBOSE=1 ;;
        x) SHOWX=1 ;;
        l) LIST=1 ;;
        *) sed -n '2,/^$/p' "$0" | sed 's/^# \{0,1\}//'; exit 2 ;;
    esac
done
shift $((OPTIND - 1))
case $PERF_SCALE in
    ''|*[!0-9.]*|*.*.*) echo "-p: SCALE must be a number, got '$PERF_SCALE'" >&2; exit 2 ;;
esac

if [ -t 1 ]; then
    RED=$'\033[31m' GREEN=$'\033[32m' YELLOW=$'\033[33m' DIM=$'\033[2m' OFF=$'\033[0m'
else
    RED= GREEN= YELLOW= DIM= OFF=
fi

# ---- which test files ------------------------------------------------------
FILES=()
if [ "$BENCH" -eq 1 ]; then
    if [ $# -eq 0 ]; then set -- test/bench/*.bench.sh; else
        for sel in "$@"; do
            [ -f "test/bench/$sel.bench.sh" ] || { echo "no benchmark for '$sel' (test/bench/$sel.bench.sh)" >&2; exit 2; }
        done
    fi
    for sel in "$@"; do
        case $sel in */*) f=$sel ;; *) f=test/bench/$sel.bench.sh ;; esac
        [ -f "$f" ] && FILES+=("$f")
    done
elif [ $# -eq 0 ]; then
    for f in test/unit/*/*.test.sh test/unit/*/*/*.test.sh; do [ -f "$f" ] && FILES+=("$f"); done
else
    for sel in "$@"; do
        mod=${sel%%.*}
        if [ "$mod" = "$sel" ]; then
            matches=(test/unit/"$mod"/*.test.sh test/unit/"$mod"/*/*.test.sh)
        else
            rest=${sel#*.}
            if [ -d "test/unit/$mod/$rest" ]; then
                matches=(test/unit/"$mod"/"$rest"/*.test.sh)
            else
                case $rest in
                    *.*) sub=${rest%.*}; func=${rest##*.}; matches=(test/unit/"$mod"/"$sub"/"$func".test.sh) ;;
                    *)   matches=(test/unit/"$mod"/"$rest".test.sh) ;;
                esac
            fi
        fi
        found=0
        for f in "${matches[@]}"; do [ -f "$f" ] && { FILES+=("$f"); found=1; }; done
        [ "$found" -eq 1 ] || { echo "no tests match '$sel'" >&2; exit 2; }
    done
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

# ---- run -------------------------------------------------------------------
TMP=$(mktemp -d "${TMPDIR:-/tmp}/shlibs-run.XXXXXX") || exit 1
trap 'rm -rf "$TMP"' EXIT
TOTAL_FAIL=0
SUMMARY=()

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

    for file in "${FILES[@]}"; do
        label=${file#test/unit/}; label=${label#test/}
        label=${label%.test.sh}; label=${label%.bench.sh}; label=${label//\//.}
        TEST_SHELL=$sname TEST_SHELL_CMD=$scmd TEST_PERF_SCALE=$PERF_SCALE TEST_NO_PERF=$NO_PERF "$scmd" test/framework/harness.sh "$ROOT/$file" > "$TMP/out" 2> "$TMP/err" < /dev/null

        status="" name="" detail=""
        flush() {
            [ -n "$status" ] || return 0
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
