# import: data.array
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_removes_every_element() {
    data.array.declare a 1 2 3
    data.array.clear a
    data.array.length a n
    assert_eq 0 "$n"
}

test_usable_after_clear() {
    data.array.declare a 1 2
    data.array.clear a
    data.array.push a x
    assert_eq "x|" "$(contents a)"
}

test_other_arrays_untouched() {
    data.array.declare a 1; data.array.declare b 2
    data.array.clear a
    assert_eq "2|" "$(contents b)"
}

test_bad_name_is_rejected() {
    assert_rc 2 "data.array.clear 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.declare a
    # declared once: declaring an existing name fails, so the loop refills it instead
    case $TEST_SHELL in
        sh) _budget=250 ;;   # emulated: element by element
        *)  _budget=100 ;;
    esac
    assert_perf "$_budget" 50 'data.array.push a 1 2 3; data.array.clear a' 'push 3 + clear'
}
