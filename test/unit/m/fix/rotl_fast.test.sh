# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.fix.rotl_fast u32 2147483649 1 r; assert_eq 3 "$r"
}

test_vectors() {
    m_fix_wordvectors fast rotl rotl_fast
}

test_words() {
    m.fix.toword i64 -9223372036854775808 w
    m.fix.rotl_fast i64 "$w" 0 r; m_assert_minword_repr "$r" -9223372036854775808
    m.fix.fromword i64 "$r" r; assert_ne '' "$r"
}

test_unknown_type() {
    assert_rc 2 'm.fix.rotl_fast x9 1 1 r'
}

test_perf() {
    assert_perf 250 500 'm.fix.rotl_fast u32 2147483649 1 r'
}
