#!/usr/bin/env bash
# Run the shlibs unit tests in every configured shell.
#
#   test/run.sh [-s "SHELLS"] [-v] [-x] [-l] [SELECTOR...]
#
#   SELECTOR   a module (array) or one function (array.get); default: everything
#   -s SHELLS  shells to use, e.g. "zsh bash" (default: all in test/shells.conf)
#   -v         list every test, not just failures
#   -x         also list expected failures (xfail) and skips with their reasons
#   -l         list the test files that would run, then exit
#
# Tests live in test/unit/<module>/<function>.test.sh; see test/README.md.
# Exit status: 0 when nothing failed (expected failures do not count), 1 otherwise.
# Written for bash 3.2+ so it runs under the system bash.

ROOT=$(cd "$(dirname "$0")/.." && pwd) || exit 1
cd "$ROOT" || exit 1

VERBOSE=0 SHOWX=0 LIST=0 WANT_SHELLS=""
while getopts "s:vxlh" opt; do
    case $opt in
        s) WANT_SHELLS=$OPTARG ;;
        v) VERBOSE=1 ;;
        x) SHOWX=1 ;;
        l) LIST=1 ;;
        *) sed -n '2,/^$/p' "$0" | sed 's/^# \{0,1\}//'; exit 2 ;;
    esac
done
shift $((OPTIND - 1))

if [ -t 1 ]; then
    RED=$'\033[31m' GREEN=$'\033[32m' YELLOW=$'\033[33m' DIM=$'\033[2m' OFF=$'\033[0m'
else
    RED= GREEN= YELLOW= DIM= OFF=
fi

# ---- which test files ------------------------------------------------------
FILES=()
if [ $# -eq 0 ]; then
    for f in test/unit/*/*.test.sh; do [ -f "$f" ] && FILES+=("$f"); done
else
    for sel in "$@"; do
        mod=${sel%%.*}
        if [ "$mod" = "$sel" ]; then
            matches=(test/unit/"$mod"/*.test.sh)
        else
            matches=(test/unit/"$mod"/"${sel#*.}".test.sh)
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
    : > "$TMP/flist"
    : > "$TMP/vlist"

    for file in "${FILES[@]}"; do
        label=${file#test/unit/}; label=${label%.test.sh}; label=${label//\//.}
        TEST_SHELL=$sname TEST_SHELL_CMD=$scmd "$scmd" test/framework/harness.sh "$ROOT/$file" > "$TMP/out" 2> "$TMP/err" < /dev/null

        if ! grep -q '^@@ END' "$TMP/out"; then
            fail=$((fail + 1))
            {
                echo "${RED}FAIL${OFF} $label  (test file did not run to completion)"
                head -n 6 "$TMP/err" | sed 's/^/    /'
                grep -v '^@@' "$TMP/out" | head -n 4 | sed 's/^/    /'
            } >> "$TMP/flist"
        fi

        status="" name="" detail=""
        flush() {
            [ -n "$status" ] || return 0
            case $status in
                PASS)  pass=$((pass + 1)); [ "$VERBOSE" -eq 1 ] && echo "  ${GREEN}PASS${OFF}  $label $name" >> "$TMP/vlist" ;;
                FAIL)  fail=$((fail + 1)); { echo "${RED}FAIL${OFF} $label $name"; printf '%s' "$detail"; } >> "$TMP/flist" ;;
                XFAIL) xfail=$((xfail + 1)); [ "$VERBOSE" -eq 1 ] && echo "  ${YELLOW}XFAIL${OFF} $label $name" >> "$TMP/vlist"
                       printf 'XFAIL %s %s\n%s' "$label" "$name" "$detail" >> "$TMP/xlist" ;;
                XPASS) xpass=$((xpass + 1)); [ "$VERBOSE" -eq 1 ] && echo "  ${YELLOW}XPASS${OFF} $label $name" >> "$TMP/vlist"
                       printf 'XPASS %s %s (passes now, remove xfail_on)\n%s' "$label" "$name" "$detail" >> "$TMP/xlist" ;;
                SKIP)  skip=$((skip + 1)); [ "$VERBOSE" -eq 1 ] && echo "  ${DIM}SKIP${OFF}  $label $name" >> "$TMP/vlist"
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
    done

    echo
    echo "== $sname ($version) =="
    [ -s "$TMP/vlist" ] && cat "$TMP/vlist"
    [ -s "$TMP/flist" ] && cat "$TMP/flist"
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
