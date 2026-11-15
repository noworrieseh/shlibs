# import: array

test_creates_with_values() {
    array.global G a 'b c' ''
    array.length G R; assert_eq 3 "$R"
    array.get G 1 R; assert_eq 'b c' "$R"
    assert_ok 'array.isarray G'
}

test_outlives_the_function() {
    _f() { array.global FG x y; }
    _f
    array.join FG , R
    assert_eq x,y "$R"
}

test_taken_name_is_status_1() {
    array.global G a
    assert_rc 1 'array.global G b'
    array.get G 0 R; assert_eq a "$R" "the array is untouched"
    S=scalar
    assert_rc 1 'array.global S'
    assert_eq scalar "$S"
}

test_declare_is_the_same_function() {
    array.declare D 1 2
    assert_ok 'array.isarray D'
    assert_rc 1 'array.global D'
}

test_bad_name_is_status_2() {
    assert_rc 2 'array.global 1bad'
    assert_rc 2 'array.global ""'
}

test_perf() {
    case $TEST_SHELL in
        sh) _budget=500 ;;
        *) _budget=250 ;;
    esac
    assert_perf "$_budget" 200 'array.global PG 1 2 3; array.undeclare PG' 'global + undeclare'
}
