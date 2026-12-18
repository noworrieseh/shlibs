# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.array
# import: data.map

test_declared_array() {
    data.array.declare A one 'two words'
    assert_ok 'data.array.isarray A'
}

test_empty_array() {
    data.array.global C
    data.array.declare E
    assert_ok 'data.array.isarray E'
    data.array.clear C
    assert_ok 'data.array.isarray C'
}

test_after_operations() {
    data.array.declare A x
    data.array.pop A
    assert_ok 'data.array.isarray A'
    data.array.copy A B
    assert_ok 'data.array.isarray B'
}

test_undeclared() {
    data.array.declare A x
    data.array.undeclare A
    assert_rc 1 'data.array.isarray A'
}

test_unset_name() { assert_rc 1 'data.array.isarray NoSuchArray'; }

test_scalar_is_not_an_array() {
    S=hello
    assert_rc 1 'data.array.isarray S'
    EMPTY=
    assert_rc 1 'data.array.isarray EMPTY'
}

test_map_is_not_an_array() {
    data.map.declare M
    data.map.set M k v
    assert_rc 1 'data.array.isarray M'
}

test_array_local_to_a_caller() {
    data.array.global L
    _f() { data.array.clear L; data.array.isarray L; }
    case $TEST_SHELL in
        dash) ;;
        *) _f() { local -a L; data.array.isarray L; } ;;
    esac
    assert_ok '_f'
}

test_bad_arguments() {
    assert_rc 2 "data.array.isarray 'bad name'"
    assert_rc 2 'data.array.isarray'
    assert_rc 2 'data.array.isarray A B'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.declare A one two three
    case $TEST_SHELL in
        bash3) _budget=250 ;;   # compgen, about 42 us
        *) _budget=100 ;;
    esac
    assert_perf "$_budget" 200 'data.array.isarray A'
}
