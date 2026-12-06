# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.fix.shr_fast u64 -1 60 r; assert_eq 15 "$r"
}

test_vectors() {
    m_fix_wordvectors fast shr shr_fast
}

test_words() {
    m.fix.toword i64 -9223372036854775808 w
    m.fix.shr_fast i64 "$w" 0 r; m_assert_minword_repr "$r" -9223372036854775808
    m.fix.fromword i64 "$r" r; assert_ne '' "$r"
}

test_unknown_type() {
    assert_rc 2 'm.fix.shr_fast x9 1 1 r'
}

test_perf() {
    assert_perf 100 500 'm.fix.shr_fast u64 -1 60 r'
}
