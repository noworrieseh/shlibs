# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.fix.and_fast u8 240 60 r; assert_eq 48 "$r"
}

test_vectors() {
    m_fix_wordvectors fast and and_fast
}

test_words() {
    m.fix.toword i64 -9223372036854775808 w
    m.fix.and_fast i64 "$w" 0 r; m_assert_minword_repr "$r" 0
    m.fix.fromword i64 "$r" r; assert_ne '' "$r"
}

test_unknown_type() {
    assert_rc 2 'm.fix.and_fast x9 1 1 r'
}

test_perf() {
    assert_perf 100 500 'm.fix.and_fast u8 240 60 r'
}
