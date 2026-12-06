# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.awk.case

test_upper_and_lower_for_ascii() {
    ext.tool.awk.case upper C 'Hello, World 1' _o; _a=$?
    assert_eq 0 "$_a"; assert_eq 'HELLO, WORLD 1' "$_o"
    ext.tool.awk.case lower en_US.UTF-8 'Hello, World 1' _o
    assert_eq 'hello, world 1' "$_o"
}

test_trailing_newlines_are_kept() {
    ext.tool.awk.case upper C "$(printf 'ab\n\n.')" _o
    assert_eq "$(printf 'AB\n\n.')" "$_o"
}

test_non_ascii_text_is_status_1_and_clears() {
    _o=stale
    ext.tool.awk.case upper en_US.UTF-8 'é' _o; _rc=$?
    assert_eq 1 "$_rc"; assert_eq '' "$_o"
}

test_turkic_and_lithuanian_locales_are_status_1() {
    for _l in tr_TR.UTF-8 az_AZ lt_LT.UTF-8 tr; do
        ext.tool.awk.case upper "$_l" i _o; _rc=$?
        assert_eq 1 "$_rc"
    done
}

test_another_first_word_is_status_2() {
    ext.tool.awk.case title C a _o; _rc=$?
    assert_eq 2 "$_rc"
}

test_status_1_without_the_tool() {
    mkdir -p "$TEST_DIR/empty"; _o=stale
    _p=$PATH; PATH=$TEST_DIR/empty
    ext.tool.awk.case upper C a _o; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"; assert_eq '' "$_o"
}

test_perf() {
    assert_perf 12000 30 "ext.tool.awk.case upper C abc _o"
}
