# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.map
# import: data.array

# values_of MAP: fills __V (a data.array), sets VN and VL (" v1 v2 ... ")
values_of() {
    data.array.local __V
    local __vo_i=0 __vo_v
    data.map.values "$1" __V || return $?
    data.array.length __V VN || return $?
    VL=' '
    while [ "$__vo_i" -lt "$VN" ]; do
        data.array.get __V "$__vo_i" __vo_v || return $?
        VL="$VL$__vo_v "
        __vo_i=$((__vo_i + 1))
    done
}

test_lists_every_value() {
    data.map.declare T
    data.map.set T color blue
    data.map.set T size large
    data.map.set T qty 5
    values_of T
    assert_eq 3 "$VN"
    assert_contains "$VL" " blue "
    assert_contains "$VL" " large "
    assert_contains "$VL" " 5 "
}

test_empty_array() {
    data.map.declare T
    values_of T
    assert_eq 0 "$VN"
}

test_value_follows_overwrite() {
    data.map.declare T
    data.map.set T k one
    data.map.set T k two
    values_of T
    assert_eq 1 "$VN"
    assert_contains "$VL" " two "
}

test_empty_values_are_kept() {
    data.map.declare T
    data.map.set T a ''
    data.map.set T b found
    data.array.local V
    local n i got empty=0 found=0
    data.map.values T V
    data.array.length V n
    assert_eq 2 "$n" "an empty value is still an element"
    i=0
    while [ "$i" -lt "$n" ]; do
        data.array.get V "$i" got
        if [ -z "$got" ]; then empty=1; elif [ "$got" = found ]; then found=1; fi
        i=$((i + 1))
    done
    assert_eq 1 "$empty" "the empty element"
    assert_eq 1 "$found" "the non-empty element"
}

test_values_are_intact() {
    data.map.declare T
    data.array.local V
    local i n found v got
    i=0
    set -- 'a b' '*' '$(touch injected)' "it's" 'say "hi"' 'x]y' '-' '--' ''
    for v in "$@"; do data.map.set T "k$i" "$v"; i=$((i + 1)); done
    data.map.values T V
    data.array.length V n
    assert_eq "$#" "$n" "one element per value"
    i=0
    while [ "$i" -lt "$n" ]; do
        data.array.get V "$i" got
        found=0
        for v in "$@"; do
            [ "$got" != "$v" ] || found=1
        done
        assert_eq 1 "$found" "value [$got] is intact"
        i=$((i + 1))
    done
    assert_no_file injected
}

test_replaces_existing_elements() {
    data.map.declare T
    data.map.set T k one
    data.array.local V
    local n got
    data.array.fill V stale 'stale 2'
    data.map.values T V
    data.array.length V n
    assert_eq 1 "$n" "old elements are dropped"
    data.array.get V 0 got
    assert_eq one "$got"
}

test_output_must_be_an_array() {
    data.map.declare T
    data.map.set T k one
    S=scalar
    assert_rc 2 'data.map.values T S'
    assert_eq scalar "$S" "a scalar is untouched"
    assert_rc 2 'data.map.values T NOPE'
}

test_prints_without_output_variable() {
    data.map.declare T
    data.map.set T k one
    assert_out one 'data.map.values T'
}

test_print_empty_prints_nothing() {
    data.map.declare T
    run 'data.map.values T'
    assert_eq 0 "$RC"
    assert_eq '' "$OUT"
}

test_works_when_ksh_arrays_is_set() {
    skip_on "bash bash3 dash ksh" "ksh_arrays is a zsh option" && return 0
    data.map.declare T
    data.map.set T alpha 1
    data.map.set T beta 2
    setopt localoptions ksh_arrays
    data.array.local V
    data.map.values T V
    data.array.length V n
    assert_eq 2 "$n"
    local i=0 v
    while [ "$i" -lt "$n" ]; do
        data.array.get V "$i" v
        case $v in 1|2) ;; *) fail "unexpected value [$v]" ;; esac
        i=$((i + 1))
    done
    data.map.clear T
    data.array.local V2
    data.map.values T V2
    data.array.length V2 n
    assert_eq 0 "$n" "values after clear"
}

# ---- performance ------------------------------------------------------------

# bash3 has no associative arrays: the portable emulation is slower (lib/data/map/DESIGN.md).
test_perf() {
    data.map.declare T; i=0; while [ "$i" -lt 50 ]; do data.map.set T "k$i" "v$i"; i=$((i + 1)); done
    data.array.local V
    case $TEST_SHELL in
        bash3|dash) _budget=5000 ;;
        *) _budget=250 ;;   # values now fills a data.array (one extra dispatch)
    esac
    assert_perf "$_budget" 50 'data.map.values T V' 'values of 50'
}
