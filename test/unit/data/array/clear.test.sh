# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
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
    data.array.append a x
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

test_clears_several_arrays() {
    data.array.declare a 1 2; data.array.declare b 3; data.array.declare c
    data.array.clear a b c; assert_eq 0 $?
    data.array.length a n; assert_eq 0 "$n" "a"
    data.array.length b n; assert_eq 0 "$n" "b"
    data.array.length c n; assert_eq 0 "$n" "c"
}

# only data.array.global and data.array.local make arrays: clear refuses any other name, checking every
# NAME before it clears one
test_a_name_that_is_not_an_array_is_status_2() {
    data.array.global clr_a 1
    assert_rc 2 'data.array.clear clr_new' "unset"
    assert_rc 1 'data.array.isarray clr_new' "not created"
    clr_s=keep; assert_rc 2 'data.array.clear clr_s' "scalar"; assert_eq keep "$clr_s" "scalar unchanged"
    assert_rc 2 'data.array.clear clr_a clr_new' "one of several"
    assert_eq "1|" "$(contents clr_a)" "nothing cleared"
}

test_a_bad_name_clears_nothing() {
    data.array.declare a 1; data.array.declare b 2
    assert_rc 2 "data.array.clear a 'bad name' b"
    assert_eq "1|" "$(contents a)" "a untouched"
    assert_eq "2|" "$(contents b)" "b untouched"
}

test_no_name_is_rejected() {
    assert_rc 2 "data.array.clear"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.declare a
    # declared once: declaring an existing name fails, so the loop refills it instead
    case $TEST_SHELL in
        dash) _budget=250 ;;   # emulated: element by element
        *)  _budget=100 ;;
    esac
    assert_perf "$_budget" 50 'data.array.append a 1 2 3; data.array.clear a' 'append 3 + clear'
    # three pushes and one clear of three arrays: about 70-90 us in every shell
    data.array.declare b; data.array.declare c
    assert_perf 400 50 'data.array.append a 1; data.array.append b 2; data.array.append c 3; data.array.clear a b c' 'append 3 arrays + clear 3'
}
