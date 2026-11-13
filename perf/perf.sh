#!/usr/bin/env bash
# Measure what lib/array costs compared with the shell's native associative
# arrays, in every shell shlibs supports.  Written for bash 3.2+ so it also runs
# under the system bash.
#
#   perf/perf.sh [-n OPS] [-r REPEATS] [-k KEYS] [-s "SHELLS"]
#
#   -n  base iteration count (default 1000; cheap scenarios scale it up)
#   -r  runs per measurement, best (minimum) is kept (default 3)
#   -k  keys in the array (default 50)
#   -s  shells to test (default "zsh bash bash3"); each name needs a
#       perf/perf-<name>.sh wrapper, like test-<name>.sh.  To add a shell later
#       (ksh, dash, ...) copy perf-bash.sh, change the shebang, and pass -s.
#
# Method: each scenario runs in a fresh process, once with N=0 and once with N.
# The difference is the cost of the N operations, free of interpreter and
# shlibs start-up.  Per-operation figures are in microseconds, minus the cost
# of the loop itself ("floor"), except for floor and fork which are shown raw.

N=1000 R=3 K=50 SHELLS="zsh bash bash3"
while getopts "n:r:k:s:h" opt; do
    case $opt in
        n) N=$OPTARG ;; r) R=$OPTARG ;; k) K=$OPTARG ;; s) SHELLS=$OPTARG ;;
        *) sed -n '2,/^$/p' "$0" | sed 's/^# \{0,1\}//'; exit 2 ;;
    esac
done

cd "$(dirname "$0")/.." || exit 1
WORK=$(mktemp -d "${TMPDIR:-/tmp}/shlibs-perf.XXXXXX") || exit 1
trap 'rm -rf "$WORK"' EXIT
TIMEFORMAT=%R

SCENARIOS="floor fork native_set native_get native_delset native_keys native_values \
lib_set lib_get lib_delset lib_keys lib_values impl_set impl_get inst_set inst_get"

# run_best WRAPPER SCENARIO COUNT -> RUN_TIME (best of R), RUN_STATUS, RUN_OPS,
# RUN_INFO, RUN_ERR.  Returns 1 if the wrapper produced no RESULT line.
run_best() {
    local w=$1 s=$2 n=$3 r=0 t res
    RUN_TIME= RUN_STATUS= RUN_OPS=0 RUN_ERR=
    while [ "$r" -lt "$R" ]; do
        t=$( { time "$w" "$s" "$n" "$K" >"$WORK/out" 2>&1; } 2>&1 )
        res=$(grep '^RESULT' "$WORK/out" | tail -1)
        if [ -z "$res" ]; then
            RUN_ERR=$(grep -v '^INFO' "$WORK/out" | head -1)
            return 1
        fi
        set -- $res
        RUN_STATUS=$2 RUN_OPS=$4
        RUN_INFO=$(grep '^INFO' "$WORK/out" | head -1)
        [ "$RUN_STATUS" = ok ] || return 0
        if [ -z "$RUN_TIME" ] || awk -v a="$t" -v b="$RUN_TIME" 'BEGIN{exit !(a<b)}'; then
            RUN_TIME=$t
        fi
        r=$((r+1))
    done
}

val() { cat "$WORK/$1.$2" 2>/dev/null || echo NA; }

# net SHELL SCENARIO: microseconds per operation minus loop overhead
net() {
    local v f
    v=$(val "$1" "$2"); f=$(val "$1" floor)
    case $v in NA|FAIL|'') echo "$v"; return ;; esac
    awk -v v="$v" -v f="$f" 'BEGIN { d = v - f; if (d < 0) d = 0; printf "%.2f", d }'
}

ratio() {
    case $1$2 in *NA*|*FAIL*|'') echo "-"; return ;; esac
    # native costs below ~0.05 us are inside measurement noise: clamp and show ">"
    awk -v a="$1" -v b="$2" 'BEGIN { c = ""; if (b < 0.05) { b = 0.05; c = ">" } printf "%s%.0fx", c, a / b }'
}

report() {
    local sh=$1 op nat lib dir ali
    printf '\n== %s ==\n' "$2"
    printf '%-9s %10s %10s %10s %10s %11s\n' "op" "native" "lib" "lib-direct" "lib-alias" "lib/native"
    for op in set get delset keys values; do
        nat=$(net "$sh" native_$op); lib=$(net "$sh" lib_$op)
        dir=$(net "$sh" impl_$op);   ali=$(net "$sh" inst_$op)
        [ "$dir" = NA ] && dir=-; [ "$ali" = NA ] && ali=-
        printf '%-9s %10s %10s %10s %10s %11s\n' "$op" "$nat" "$lib" "$dir" "$ali" "$(ratio "$lib" "$nat")"
    done
    printf 'microseconds per op, loop overhead removed.  reference: empty loop %s us, $(echo x) %s us\n' \
        "$(val "$sh" floor)" "$(val "$sh" fork)"
}

echo "lib/array benchmark: N=$N keys=$K best-of-$R"
for sh in $SHELLS; do
    w=./perf/perf-$sh.sh
    if [ ! -x "$w" ]; then printf '\n== %s ==\nno wrapper %s\n' "$sh" "$w"; continue; fi
    if ! run_best "$w" noop 0 || [ "$RUN_STATUS" != ok ]; then
        printf '\n== %s ==\nunsupported: shlibs does not load (%s)\n' "$sh" "${RUN_ERR:-no output}"
        continue
    fi
    info=$(echo "$RUN_INFO" | cut -d' ' -f2-)
    printf '\n[%s] measuring %s ...' "$sh" "$info" >&2
    for sc in $SCENARIOS; do
        run_best "$w" "$sc" 0 || { echo NA > "$WORK/$sh.$sc"; continue; }
        if [ "$RUN_STATUS" = NA ]; then echo NA > "$WORK/$sh.$sc"; continue; fi
        base=$RUN_TIME
        run_best "$w" "$sc" "$N"
        if [ "$RUN_STATUS" != ok ] || [ "${RUN_OPS:-0}" -eq 0 ]; then echo FAIL > "$WORK/$sh.$sc"; continue; fi
        awk -v t="$RUN_TIME" -v b="$base" -v o="$RUN_OPS" \
            'BEGIN { d = t - b; if (d < 0) d = 0; printf "%.2f\n", d * 1e6 / o }' > "$WORK/$sh.$sc"
        printf '.' >&2
    done
    printf '\n' >&2
    report "$sh" "$sh ($info)"
done
