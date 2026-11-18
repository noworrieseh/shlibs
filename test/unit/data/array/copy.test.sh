# import: data.array
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_copies_every_element_in_order() {
    data.array.declare s x 'b c' '' z
    assert_ok 'data.array.copy s d'
    assert_eq "x|b c||z|" "$(contents d)"
}

test_copy_is_independent() {
    data.array.declare s 1 2 3
    data.array.copy s d
    data.array.set d 0 X
    data.array.push d 4
    data.array.pop s
    assert_eq "1|2|" "$(contents s)"
    assert_eq "X|2|3|4|" "$(contents d)"
}

test_empty_array() {
    data.array.declare s
    assert_ok 'data.array.copy s d'
    data.array.length d n
    assert_eq 0 "$n"
    assert_ok 'data.array.push d x'
}

test_hostile_elements() {
    data.array.declare s '$HOME' '$(touch cmdsub)' '`touch bt`' "it's" 'say "hi"' 'back\slash' '*' '@' "x
y"
    data.array.copy s d
    assert_eq "$(contents s)" "$(contents d)"
    assert_no_file cmdsub; assert_no_file bt
}

test_taken_destination_is_status_1() {
    data.array.declare s 1 2
    data.array.declare d keep
    assert_rc 1 'data.array.copy s d'
    assert_eq "keep|" "$(contents d)" "destination untouched"
    _x=scalar
    assert_rc 1 'data.array.copy s _x'
    assert_rc 1 'data.array.copy s s' "onto itself"
}

test_missing_source_is_status_1() {
    assert_rc 1 'data.array.copy nope d'
    assert_ok 'data.array.declare d' "nothing was declared"
}

test_bad_names_are_status_2() {
    data.array.declare s 1
    assert_rc 2 'data.array.copy 1bad d'
    assert_rc 2 'data.array.copy s 1bad'
    assert_rc 2 'data.array.copy "" d'
    assert_rc 2 'data.array.copy s ""'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.declare s a b c d e f g h i j
    case $TEST_SHELL in
        sh) _budget=500 ;;      # emulated: element by element
        bash3) _budget=250 ;;   # bash 3.2 is slower here
        *)  _budget=100 ;;
    esac
    _i=0
    assert_perf "$_budget" 20 'data.array.copy s "d$_i"; _i=$((_i + 1))' 'data.array.copy (10 elements)'
}
