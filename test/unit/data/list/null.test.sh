# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.list
# import: data.array
. "$TEST_ROOT/test/unit/data/array/_helpers.sh"

test_empty_list_is_null() {
    data.array.global L
    data.list.list L
    assert_rc 0 'data.list.null L'
}

test_absent_list_is_status_2() {
    assert_rc 2 'data.list.null NOPE'
}

test_non_empty_list_is_not_null() {
    data.array.global L
    data.list.list L a
    assert_rc 1 'data.list.null L'
}

test_an_empty_string_element_is_not_null() {
    data.array.global L
    data.list.list L ''
    assert_rc 1 'data.list.null L'
}

test_bad_arguments() {
    assert_rc 2 "data.list.null 'bad name'"
    assert_rc 2 'data.list.null'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 250 500 'data.list.null L'
}
