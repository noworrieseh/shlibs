# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.sed.resub

test_replaces_every_match() {
    ext.tool.sed.resub 'a+' 'X' 'baaacaad' _o; _rc=$?
    assert_eq 0 "$_rc"; assert_eq bXcXd "$_o"
}

test_groups_and_ampersand_in_the_replacement() {
    ext.tool.sed.resub '([a-z]+)-([0-9]+)' '\2:\1(&)' 'ab-12' _o
    assert_eq '12:ab(ab-12)' "$_o"
}

test_no_match_leaves_the_text_and_is_status_0() {
    ext.tool.sed.resub 'z' 'Q' 'abc' _o; _rc=$?
    assert_eq 0 "$_rc"; assert_eq abc "$_o"
}

test_a_bad_expression_is_status_2_and_clears_outvar() {
    _o=stale
    ext.tool.sed.resub 'a(' 'X' 'abc' _o 2>/dev/null; _rc=$?
    assert_eq 2 "$_rc"; assert_eq '' "$_o"
}

test_missing_sed_is_status_1() {
    mkdir -p "$TEST_DIR/empty"; _o=stale
    _p=$PATH; PATH=$TEST_DIR/empty
    ext.tool.sed.resub a b c _o; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"; assert_eq '' "$_o"
}

test_perf() {
    assert_perf 12000 30 "ext.tool.sed.resub a b banana _o"
}
