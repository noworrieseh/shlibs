# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.awk.match

test_leftmost_longest_match() {
    ext.tool.awk.match 0 'a|ab' 'xaby' _o; _rc=$?
    assert_eq 0 "$_rc"; assert_eq ab "$_o"
}

test_ignore_case_keeps_the_texts_own_letters() {
    ext.tool.awk.match 1 'ab' 'xABy' _o
    assert_eq AB "$_o"
}

test_no_match_is_status_3_and_clears() {
    _o=stale
    ext.tool.awk.match 0 'z' 'abc' _o; _rc=$?
    assert_eq 3 "$_rc"; assert_eq '' "$_o"
}

test_backslashes_in_the_text_are_not_read_as_escapes() {
    ext.tool.awk.match 0 'a.b' 'a\b' _o
    assert_eq 'a\b' "$_o"
}

test_an_ere_awk_cannot_compile_is_status_2() {
    _o=stale
    ext.tool.awk.match 0 'a(' 'abc' _o 2>/dev/null; _rc=$?
    assert_eq 2 "$_rc"; assert_eq '' "$_o"
}

test_missing_awk_is_status_1() {
    mkdir -p "$TEST_DIR/empty"
    _p=$PATH; PATH=$TEST_DIR/empty
    ext.tool.awk.match 0 a a _o; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
}

test_perf() {
    assert_perf 12000 30 "ext.tool.awk.match 0 b abc _o"
}
