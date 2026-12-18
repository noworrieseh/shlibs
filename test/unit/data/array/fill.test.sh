# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.array
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_replaces() {
    data.array.global A
    data.array.fill A a b c
    assert_eq "a|b|c|" "$(contents A)"
    data.array.fill A x
    assert_eq "x|" "$(contents A)"
    data.array.fill A
    assert_eq "" "$(contents A)"
    data.array.length A n
    assert_eq 0 "$n"
}

test_special_values() {
    data.array.global A
    data.array.fill A 'a b' '' '$(echo hi)' '*'
    assert_eq 'a b||$(echo hi)|*|' "$(contents A)"
}

test_bad_name() {
    assert_rc 2 "data.array.fill 'bad name'"
    assert_rc 2 "data.array.fill 1bad x"
}

test_argument_count() {
    data.array.global ac_A
    data.array.fill ac_A a b
    assert_rc 2 'data.array.fill' "too few"
    assert_eq "a|b|" "$(contents ac_A)" "unchanged"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        dash) _budget=250 ;;
        *)  _budget=100 ;;
    esac
    assert_perf "$_budget" 100 'data.array.fill A 1 2 3'
}

# fill does not create: the array must come from data.array.global or data.array.local
test_a_name_that_is_not_an_array_is_status_2() {
    assert_rc 2 'data.array.fill fl_new a' "unset"
    assert_rc 1 'data.array.isarray fl_new' "not created"
    fl_s=keep; assert_rc 2 'data.array.fill fl_s a' "scalar"; assert_eq keep "$fl_s"
}
