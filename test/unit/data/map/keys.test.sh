# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.map
# import: data.array

# keys_of MAP: fills __K (a data.array), sets KN and KL (" k1 k2 ... ")
keys_of() {
    data.array.local __K
    local __ko_i=0 __ko_v
    data.map.keys "$1" __K || return $?
    data.array.length __K KN || return $?
    KL=' '
    while [ "$__ko_i" -lt "$KN" ]; do
        data.array.get __K "$__ko_i" __ko_v || return $?
        KL="$KL$__ko_v "
        __ko_i=$((__ko_i + 1))
    done
}

test_lists_every_key() {
    data.map.declare T
    data.map.set T color blue
    data.map.set T size large
    data.map.set T qty 5
    keys_of T
    assert_eq 3 "$KN"
    assert_contains "$KL" " color "
    assert_contains "$KL" " size "
    assert_contains "$KL" " qty "
}

test_empty_array() {
    data.map.declare T
    keys_of T
    assert_eq 0 "$KN"
}

test_deleted_key_is_gone() {
    data.map.declare T
    data.map.set T a 1; data.map.set T b 2
    data.map.delete T a
    keys_of T
    assert_eq 1 "$KN"
    assert_contains "$KL" " b "
}

test_keys_are_intact() {
    data.map.declare T
    data.array.local K
    local i n found k got
    set -- 'a b' '*' '$(touch injected)' "it's" 'say "hi"' 'x]y' '-' '--'
    for k in "$@"; do data.map.set T "$k" v; done
    data.map.keys T K
    data.array.length K n
    assert_eq "$#" "$n" "one element per key"
    i=0
    while [ "$i" -lt "$n" ]; do
        data.array.get K "$i" got
        found=0
        for k in "$@"; do
            [ "$got" != "$k" ] || found=1
        done
        assert_eq 1 "$found" "key [$got] is intact"
        i=$((i + 1))
    done
    assert_no_file injected
}

test_replaces_existing_elements() {
    data.map.declare T
    data.map.set T only 1
    data.array.local K
    local n got
    data.array.fill K stale 'stale 2'
    data.map.keys T K
    data.array.length K n
    assert_eq 1 "$n" "old elements are dropped"
    data.array.get K 0 got
    assert_eq only "$got"
}

test_output_must_be_an_array() {
    data.map.declare T
    data.map.set T a 1
    S=scalar
    assert_rc 2 'data.map.keys T S'
    assert_eq scalar "$S" "a scalar is untouched"
    assert_rc 2 'data.map.keys T NOPE'
}

test_prints_without_output_variable() {
    data.map.declare T
    data.map.set T only 1
    assert_out only 'data.map.keys T'
}

test_print_empty_prints_nothing() {
    data.map.declare T
    run 'data.map.keys T'
    assert_eq 0 "$RC"
    assert_eq '' "$OUT"
}

test_works_when_ksh_arrays_is_set() {
    skip_on "bash bash3 dash ksh" "ksh_arrays is a zsh option" && return 0
    data.map.declare T
    data.map.set T alpha 1
    data.map.set T beta 2
    setopt localoptions ksh_arrays
    data.array.local K
    data.map.keys T K
    data.array.length K n
    assert_eq 2 "$n"
    local i=0 v
    while [ "$i" -lt "$n" ]; do
        data.array.get K "$i" v
        case $v in alpha|beta) ;; *) fail "unexpected key [$v]" ;; esac
        i=$((i + 1))
    done
    data.array.local V
    local vstr
    data.map.values T V
    data.array.join V ' ' vstr
    assert_contains " $vstr " " 1 "
    data.map.clear T
    data.array.local K2
    data.map.keys T K2
    data.array.length K2 n
    assert_eq 0 "$n" "keys after clear"
}

# ---- performance ------------------------------------------------------------

# bash3 has no associative arrays: the portable emulation is slower (lib/data/map/DESIGN.md).
test_perf() {
    data.map.declare T; i=0; while [ "$i" -lt 50 ]; do data.map.set T "k$i" "v$i"; i=$((i + 1)); done
    data.array.local K
    case $TEST_SHELL in
        bash3|dash) _budget=5000 ;;
        *) _budget=250 ;;   # keys now fills a data.array (one extra dispatch)
    esac
    assert_perf "$_budget" 50 'data.map.keys T K' 'keys of 50'
}
