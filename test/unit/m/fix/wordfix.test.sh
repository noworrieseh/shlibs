# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix.wordfix
# import: data.array
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_fix() {
    data.array.global __tw_a 1 -9223372036854775808 3
    m.fix.wordfix __tw_a
    data.array.get __tw_a 1 r; m_assert_minword_text "$r"
    assert_eq -9223372036854775807 "$(( r + 1 ))"
    data.array.get __tw_a 0 r; assert_eq 1 "$r"
    data.array.undeclare __tw_a
}

test_errors() {
    assert_rc 2 'm.fix.wordfix'
    assert_rc 2 'm.fix.wordfix 1bad'
}

test_perf() {
    data.array.global __tw_p 1 2 3 4
    assert_perf 2500 100 'm.fix.wordfix __tw_p'
    data.array.undeclare __tw_p
}
