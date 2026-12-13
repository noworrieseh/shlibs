# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: m.fix
. "$TEST_ROOT/test/unit/m/_helpers.sh"

test_examples() {
    if [ "$TEST_SHELL" = ksh ]; then
        # ksh93 (lib/m/fix/_expr.ksh): a 32-bit left shift cuts its operand first, and 64 bits have none
        m.fix.expr rotr u32 x 7 r; assert_eq '((((x) & 127) << 25) | (((x) & 4294967295) >> 7))' "$r"
        assert_rc 2 'm.fix.expr xor u64 a 5 r'
    else
        m.fix.expr rotr u32 x 7 r; assert_eq '((((x) << 25) & 4294967295) | (((x) & 4294967295) >> 7))' "$r"
        m.fix.expr xor u64 a 5 r; assert_eq '((a) ^ (5))' "$r"
    fi
    m.fix.expr add_wrap u8 a b r; assert_eq '(((a) + (b)) & 255)' "$r"
    m.fix.expr add_wrap i8 a b r; assert_eq '(((((a) + (b)) & 255) ^ 128) - 128)' "$r"
    local x=123456789
    m.fix.expr rotr u32 x 7 r; assert_eq 705607578 "$(( $r ))"
    m.fix.expr rotr u32 x n r; local n=7; assert_eq 705607578 "$(( $r ))" "a count held in a name"
    m.fix.expr add_wrap u32 "$r" 1 r; assert_eq 705607579 "$(( $r ))" "expressions compose"
}

test_vectors() {
    m_fix_wordvectors expr add_wrap
    m_fix_wordvectors expr sub_wrap
    m_fix_wordvectors expr mul_wrap
    m_fix_wordvectors expr neg_wrap
    m_fix_wordvectors expr and
    m_fix_wordvectors expr or
    m_fix_wordvectors expr xor
    m_fix_wordvectors expr not
    m_fix_wordvectors expr shl
    m_fix_wordvectors expr shr
    m_fix_wordvectors expr rotl
    m_fix_wordvectors expr rotr
}

test_print() {
    assert_out '((a) & (b))' 'm.fix.expr and u8 a b'
}

test_errors() {
    assert_rc 2 'm.fix.expr'
    assert_rc 2 'm.fix.expr add_wrap u8 a'
    assert_rc 2 'm.fix.expr popcount u8 a r'
    assert_rc 2 'm.fix.expr add_wrap x8 a b r'
    assert_rc 2 'm.fix.expr add_wrap u8 a b 1bad'
    assert_rc 2 'm.fix.expr not u8 a b c'
    r=old; m.fix.expr add_wrap u8 'a[$(echo hi)]' b r; assert_eq 2 $? "no subscripts or expansions"; assert_empty "$r"
    assert_rc 2 'm.fix.expr add_wrap u8 "\$a" b r'
    assert_rc 2 "m.fix.expr add_wrap u8 '' b r"
}

test_perf() {
    case $TEST_SHELL in
        ksh) assert_perf 1000 200 'm.fix.expr rotr u32 x 13 r' ;;
        *) assert_perf 1000 200 'm.fix.expr rotr u64 x 13 r' ;;
    esac
}
