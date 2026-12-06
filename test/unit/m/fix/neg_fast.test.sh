# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.fix.neg_fast i8 -128 r; assert_eq -128 "$r"
}

test_vectors() {
    m_fix_wordvectors fast neg_wrap neg_fast
}

test_words() {
    m.fix.toword i64 -9223372036854775808 w
    m.fix.neg_fast i64 "$w" r; m_assert_minword_repr "$r" -9223372036854775808
    m.fix.fromword i64 "$r" r; assert_ne '' "$r"
}

test_unknown_type() {
    assert_rc 2 'm.fix.neg_fast x9 1 r'
}

test_perf() {
    assert_perf 100 500 'm.fix.neg_fast i8 -128 r'
}
