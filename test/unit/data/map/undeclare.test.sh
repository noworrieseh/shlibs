# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.map
# import: data.array

test_array_no_longer_exists() {
    data.map.declare T
    data.map.set T a 1
    data.map.undeclare T
    assert_rc 1 'data.map.ismap T'
    assert_rc 2 'data.map.has T a'
}


test_no_variable_is_left() {
    # the portable emulation is many variables (NAME__tab, NAME__n, NAME__t<B>, NAME__itemN_k/_v)
    data.map.declare UNDQ
    i=0
    while [ $i -lt 50 ]; do data.map.set UNDQ "k$i" "v$i"; i=$((i + 1)); done
    data.map.delete UNDQ k7
    data.map.undeclare UNDQ
    assert_no_vars UNDQ
}

test_can_declare_again() {
    data.map.declare T
    data.map.set T a 1
    data.map.undeclare T
    data.map.declare T
    data.array.local K
    local n
    data.map.keys T K
    data.array.length K n
    assert_eq 0 "$n" "new array is empty"
}

test_argument_count() {
    assert_rc 2 'data.map.undeclare' "no NAME"
}

test_several_maps() {
    data.map.declare UNQ1; data.map.declare UNQ2; data.map.declare UNQ3; data.map.declare keep
    data.map.set UNQ1 a 1; data.map.set UNQ2 b 2; data.map.set keep k v
    data.map.undeclare UNQ1 UNQ2 UNQ3
    assert_eq 0 "$?"
    assert_rc 1 'data.map.ismap UNQ1'
    assert_rc 1 'data.map.ismap UNQ2'
    assert_rc 1 'data.map.ismap UNQ3'
    assert_no_vars UNQ1
    assert_no_vars UNQ2
    assert_no_vars UNQ3
    data.map.get keep k r
    assert_eq v "$r" "other maps untouched"
}

test_a_bad_name_among_several_removes_nothing() {
    data.map.declare A; data.map.declare B
    data.map.set A k 1; data.map.set B k 2
    data.map.undeclare A neverdeclared B
    assert_eq 2 "$?" "not a map"
    data.map.get A k r; assert_eq 1 "$r" "A unchanged"
    data.map.get B k r; assert_eq 2 "$r" "B unchanged"
    _s=keep
    data.map.undeclare A _s B
    assert_eq 2 "$?" "a scalar"
    assert_eq keep "$_s"
    data.map.get A k r; assert_eq 1 "$r" "A unchanged"
}

test_a_read_only_map_among_several_removes_nothing() {
    data.map.declare A; data.map.declare RO
    data.map.set A k 1; data.map.set RO k 2
    data.map.readonly RO
    data.map.undeclare A RO
    assert_eq 1 "$?" "read-only"
    data.map.get A k r; assert_eq 1 "$r" "A unchanged"
    data.map.get RO k r; assert_eq 2 "$r" "RO unchanged"
    data.map.undeclare A RO neverdeclared
    assert_eq 2 "$?" "2 wins over 1"
    assert_ok 'data.map.ismap A'
}

test_a_name_given_twice() {
    data.map.declare T
    data.map.set T a 1
    data.map.undeclare T T
    assert_eq 0 "$?"
    assert_rc 1 'data.map.ismap T'
}

# ---- performance ------------------------------------------------------------

# bash3 has no associative arrays: the portable emulation is slower (lib/data/map/DESIGN.md).
test_perf() {
    case $TEST_SHELL in
        bash3|dash) _budget=500 ;;
        *) _budget=250 ;;
    esac
    assert_perf "$_budget" 200 'data.map.declare T; data.map.undeclare T' 'declare + undeclare'
}
