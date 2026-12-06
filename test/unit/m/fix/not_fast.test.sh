# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.fix.not_fast u8 0 r; assert_eq 255 "$r"
}

test_vectors() {
    m_fix_wordvectors fast not not_fast
}

test_words() {
    m.fix.toword i64 -9223372036854775808 w
    m.fix.not_fast i64 "$w" r; m_assert_minword_repr "$r" 9223372036854775807
    m.fix.fromword i64 "$r" r; assert_ne '' "$r"
}

test_unknown_type() {
    assert_rc 2 'm.fix.not_fast x9 1 r'
}

test_perf() {
    assert_perf 100 500 'm.fix.not_fast u8 0 r'
}
