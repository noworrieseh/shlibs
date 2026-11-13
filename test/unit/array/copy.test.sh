# import: array
. "$TEST_ROOT/test/unit/array/_helpers.sh"

test_copies_every_element_in_order() {
    array.declare s x 'b c' '' z
    assert_ok 'array.copy s d'
    assert_eq "x|b c||z|" "$(contents d)"
}

test_copy_is_independent() {
    array.declare s 1 2 3
    array.copy s d
    array.set d 0 X
    array.push d 4
    array.pop s
    assert_eq "1|2|" "$(contents s)"
    assert_eq "X|2|3|4|" "$(contents d)"
}

test_empty_array() {
    array.declare s
    assert_ok 'array.copy s d'
    array.length d n
    assert_eq 0 "$n"
    assert_ok 'array.push d x'
}

test_hostile_elements() {
    array.declare s '$HOME' '$(touch cmdsub)' '`touch bt`' "it's" 'say "hi"' 'back\slash' '*' '@' "x
y"
    array.copy s d
    assert_eq "$(contents s)" "$(contents d)"
    assert_no_file cmdsub; assert_no_file bt
}

test_taken_destination_is_status_1() {
    array.declare s 1 2
    array.declare d keep
    assert_rc 1 'array.copy s d'
    assert_eq "keep|" "$(contents d)" "destination untouched"
    _x=scalar
    assert_rc 1 'array.copy s _x'
    assert_rc 1 'array.copy s s' "onto itself"
}

test_missing_source_is_status_1() {
    assert_rc 1 'array.copy nope d'
    assert_ok 'array.declare d' "nothing was declared"
}

test_bad_names_are_status_2() {
    array.declare s 1
    assert_rc 2 'array.copy 1bad d'
    assert_rc 2 'array.copy s 1bad'
    assert_rc 2 'array.copy "" d'
    assert_rc 2 'array.copy s ""'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    array.declare s a b c d e f g h i j
    case $TEST_SHELL in
        sh) _budget=500 ;;   # emulated: element by element
        *)  _budget=100 ;;
    esac
    _i=0
    assert_perf "$_budget" 20 'array.copy s "d$_i"; _i=$((_i + 1))' 'array.copy (10 elements)'
}
