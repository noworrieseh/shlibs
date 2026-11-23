# import: m.fix
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    m.fix.add_fast u32 4294967295 1 r; assert_eq 0 "$r"
}

test_vectors() {
    m_fix_wordvectors fast add_wrap add_fast
}

test_words() {
    m.fix.toword i64 -9223372036854775808 w
    m.fix.add_fast i64 "$w" 0 r; assert_ne -9223372036854775808 "$r" "-2^63 never comes back as plain text"
    m.fix.fromword i64 "$r" r; assert_ne '' "$r"
}

test_unknown_type() {
    assert_rc 2 'm.fix.add_fast x9 1 1 r'
}

test_perf() {
    assert_perf 100 500 'm.fix.add_fast u32 4294967295 1 r'
}
