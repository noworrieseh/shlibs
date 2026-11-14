# import: array
# import: map

test_declared_array() {
    array.declare A one 'two words'
    assert_ok 'array.isarray A'
}

test_empty_array() {
    array.declare E
    assert_ok 'array.isarray E'
    array.clear C
    assert_ok 'array.isarray C'
}

test_after_operations() {
    array.declare A x
    array.pop A
    assert_ok 'array.isarray A'
    array.copy A B
    assert_ok 'array.isarray B'
}

test_undeclared() {
    array.declare A x
    array.undeclare A
    assert_rc 1 'array.isarray A'
}

test_unset_name() { assert_rc 1 'array.isarray NoSuchArray'; }

test_scalar_is_not_an_array() {
    S=hello
    assert_rc 1 'array.isarray S'
    EMPTY=
    assert_rc 1 'array.isarray EMPTY'
}

test_map_is_not_an_array() {
    map.declare M
    map.set M k v
    assert_rc 1 'array.isarray M'
}

test_array_local_to_a_caller() {
    _f() { array.clear L; array.isarray L; }
    case $TEST_SHELL in
        sh) ;;
        *) _f() { local -a L; array.isarray L; } ;;
    esac
    assert_ok '_f'
}

test_bad_arguments() {
    assert_rc 2 "array.isarray 'bad name'"
    assert_rc 2 'array.isarray'
    assert_rc 2 'array.isarray A B'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    array.declare A one two three
    case $TEST_SHELL in
        bash3) _budget=5000 ;;   # declare -p in a subshell
        *) _budget=100 ;;
    esac
    assert_perf "$_budget" 200 'array.isarray A'
}
