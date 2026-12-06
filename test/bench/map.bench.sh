#!/usr/bin/env bash
# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# Benchmark: lib/data/map against the shell's own associative arrays.
#
#   test/run.sh -b map              all shells in test/shells.conf
#   test/run.sh -b -s zsh map       one shell
#   test/bench/data.map.bench.sh [-s SHELLS]   the same: run directly, it hands over to test/run.sh
#
# Each test times one operation on a BENCH_K-key array four ways: the public alias
# (data.map.get), the per-shell function called directly (__data_map_get), the instance alias
# made by data.map.declare (OPT.get) and, in bash 4+ and zsh, the native array (A[$k]).
# Figures are microseconds per call: best of 3 runs of BENCH_N calls, with the loop
# and the key computation subtracted.  The figures are reported, not judged (budgets
# are in the unit tests' test_perf); a test fails only when a call cannot be run or
# the array is wrong after the run.  Shells without native associative arrays (bash
# 3.2) run the portable default and show "n/a" for native.  Results for one machine
# are recorded in lib/data/map/DESIGN.md.
# import: data.map
# import: data.array

# Run directly (not sourced by the harness, which sets TEST_FILE): hand over to run.sh.
if [ -z "${TEST_FILE:-}" ]; then
    exec "${0%/*}/../run.sh" -b "$@" map
fi

BENCH_K=50      # keys in the array
BENCH_N=500     # calls per measurement

bench_has_native() {
    case $SHLIBS_SHELL_INT in
        bash) shlibs.bashbefore 4 0 && return 1; return 0 ;;
        zsh) return 0 ;;
    esac
    return 1
}

setup() {
    data.map.declare OPT
    data.array.global __c_keys
    data.array.global __c_values
    __b=0
    while [ "$__b" -lt "$BENCH_K" ]; do
        data.map.set OPT "k$__b" val
        __b=$((__b + 1))
    done
    if bench_has_native; then
        typeset -gA A
        __b=0
        while [ "$__b" -lt "$BENCH_K" ]; do
            eval "A[k$__b]=val"
            __b=$((__b + 1))
        done
    fi
    k=k0
    # what the measured loops add before each call: subtracted from every figure
    perf "$BENCH_N" '__b=$((__b + 1)); k=k$((__b % BENCH_K))'
    BENCH_KEY=$PERF_CENTI
    perf 20 'v=$(echo x)'
    BENCH_FORK=$PERF_CENTI
}

# bench_time BODY: time BODY with $k cycling over the keys; hundredths of a
# microsecond in BENCH_T, or empty when BODY is "-" or its command does not exist.
bench_time() {
    BENCH_T=
    [ "$1" = - ] && return 0
    run_allow_missing "$1"
    [ "$RC" -eq 127 ] && return 0
    perf "$BENCH_N" '__b=$((__b + 1)); k=k$((__b % BENCH_K)); '"$1"
    BENCH_T=$(( PERF_CENTI - BENCH_KEY ))
    [ "$BENCH_T" -lt 0 ] && BENCH_T=0
}

bench_us() {
    [ -n "$1" ] || { printf 'n/a'; return; }
    awk -v c="$1" 'BEGIN { printf "%.2f", c / 100 }'
}

# bench_row OP LIB DIRECT ALIAS NATIVE_BASH NATIVE_ZSH ("-" = not measured)
bench_row() {
    [ -n "$BENCH_KEY" ] || { skip_on all "no microsecond clock (needs bash 5+, zsh or perl)"; return 0; }
    __r_op=$1
    bench_time "$2"; __r_lib=$BENCH_T
    bench_time "$3"; __r_dir=$BENCH_T
    bench_time "$4"; __r_ali=$BENCH_T
    __r_nat=
    if bench_has_native; then
        if [ "$SHLIBS_SHELL_INT" = zsh ]; then bench_time "$6"; else bench_time "$5"; fi
        __r_nat=$BENCH_T
    fi
    __r_ratio=
    if [ -n "$__r_nat" ] && [ -n "$__r_lib" ]; then
        __r_ratio=$(awk -v l="$__r_lib" -v n="$__r_nat" \
            'BEGIN { c = ""; if (n < 5) { n = 5; c = ">" } printf "  (%s%.0fx native)", c, l / n }')
    fi
    note "$(printf '%-7s map %8s  direct %8s  alias %8s  native %8s%s' "$__r_op" \
        "$(bench_us "$__r_lib")" "$(bench_us "$__r_dir")" "$(bench_us "$__r_ali")" \
        "$(bench_us "$__r_nat")" "$__r_ratio")"
    [ -n "$__r_lib" ] || fail "$__r_op: '$2' could not be run"
}

# the array must hold every key, with the value "val", after the run
bench_check() {
    data.map.keys OPT __c_keys
    data.array.length __c_keys __c_n
    assert_eq "$BENCH_K" "$__c_n" "map key count after $1"
    data.map.get OPT k7 __c_v
    assert_eq val "$__c_v" "map value after $1"
    if bench_has_native; then
        eval '__c_n=${#A[@]}'
        assert_eq "$BENCH_K" "$__c_n" "native key count after $1"
    fi
}

test_reference() {
    [ -n "$BENCH_KEY" ] || { skip_on all "no microsecond clock (needs bash 5+, zsh or perl)"; return 0; }
    note "keys $BENCH_K, $BENCH_N calls per figure, microseconds per call"
    note "one subshell \$(echo x): $(bench_us "$BENCH_FORK") us"
}

test_set() {
    bench_row set 'data.map.set OPT "$k" val' '__data_map_set OPT "$k" val' 'OPT.set "$k" val' \
        'A[$k]=val' 'A[$k]=val'
    bench_check set
}

test_get() {
    bench_row get 'data.map.get OPT "$k" r' '__data_map_get OPT "$k" r' 'OPT.get "$k" r' \
        'r=${A[$k]}' 'r=${A[$k]}'
    bench_check get
}

test_has() {
    bench_row has 'data.map.has OPT "$k"' '__data_map_has OPT "$k"' 'OPT.has "$k"' \
        '[ -n "${A[$k]+x}" ]' '(( ${+A[$k]} ))'
    bench_check has
}

test_delset() {
    bench_row delset 'data.map.delete OPT "$k"; data.map.set OPT "$k" val' \
        '__data_map_delete OPT "$k"; __data_map_set OPT "$k" val' \
        'OPT.delete "$k"; OPT.set "$k" val' \
        "unset 'A[\$k]'; A[\$k]=val" 'unset "A[$k]"; A[$k]=val'
    bench_check delete+set
}

test_keys() {
    bench_row keys 'data.map.keys OPT __c_keys' '__data_map_keys OPT __c_keys' 'OPT.keys __c_keys' \
        'ks=("${!A[@]}")' 'ks=("${(@k)A}")'
    bench_check keys
}

test_values() {
    bench_row values 'data.map.values OPT __c_values' '__data_map_values OPT __c_values' 'OPT.values __c_values' \
        'vs=("${A[@]}")' 'vs=("${(@v)A}")'
    bench_check values
}
