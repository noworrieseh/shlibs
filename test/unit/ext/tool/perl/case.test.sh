# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.perl.case

test_upper_and_lower_for_ascii_and_utf8_letters() {
    ext.tool.perl.case upper en_US.UTF-8 'Hello, ñandú é 1' _o; _a=$?
    assert_eq 0 "$_a"; assert_eq 'HELLO, ÑANDÚ É 1' "$_o"
    ext.tool.perl.case lower en_US.UTF-8 'ÑANDÚ É Hello' _o
    assert_eq 'ñandú é hello' "$_o"
    ext.tool.perl.case upper C.UTF-8 'abc' _o
    assert_eq 'ABC' "$_o"
}

test_trailing_newlines_are_kept() {
    ext.tool.perl.case upper en_US.UTF-8 "$(printf 'ab\n\n.')" _o
    assert_eq "$(printf 'AB\n\n.')" "$_o"
}

test_a_letter_with_a_longer_other_case_stays_so_the_length_is_kept() {
    ext.tool.perl.case upper en_US.UTF-8 'straße' _o
    assert_eq 'STRAßE' "$_o"
}

test_a_locale_that_is_not_utf8_is_status_1_and_clears() {
    for _l in C POSIX de_DE.ISO-8859-1 nonexistent; do
        _o=stale
        ext.tool.perl.case upper "$_l" 'é' _o; _rc=$?
        assert_eq 1 "$_rc" "$_l"; assert_eq '' "$_o" "$_l"
    done
}

test_turkic_and_lithuanian_locales_are_status_1() {
    for _l in tr_TR.UTF-8 az_AZ.UTF-8 lt_LT.UTF-8 tr; do
        ext.tool.perl.case upper "$_l" i _o; _rc=$?
        assert_eq 1 "$_rc" "$_l"
    done
}

test_another_first_word_is_status_2() {
    ext.tool.perl.case title en_US.UTF-8 a _o; _rc=$?
    assert_eq 2 "$_rc"
    ext.tool.perl.case upper en_US.UTF-8 a; _rc=$?
    assert_eq 2 "$_rc" "a missing OUTVAR"
}

test_status_1_without_the_tool() {
    mkdir -p "$TEST_DIR/empty"; _o=stale
    _p=$PATH; PATH=$TEST_DIR/empty
    ext.tool.perl.case upper en_US.UTF-8 a _o; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"; assert_eq '' "$_o"
}
