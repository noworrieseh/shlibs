# import: array
. "$TEST_ROOT/test/unit/array/_helpers.sh"

test_removes_every_element() {
    array.declare a 1 2 3
    array.clear a
    array.length a n
    assert_eq 0 "$n"
}

test_usable_after_clear() {
    array.declare a 1 2
    array.clear a
    array.push a x
    assert_eq "x|" "$(contents a)"
}

test_other_arrays_untouched() {
    array.declare a 1; array.declare b 2
    array.clear a
    assert_eq "2|" "$(contents b)"
}

test_bad_name_is_rejected() {
    assert_rc 2 "array.clear 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    array.declare a
    # declared once: declaring an existing name fails, so the loop refills it instead
    assert_perf 100 50 'array.push a 1 2 3; array.clear a' 'push 3 + clear'
}
