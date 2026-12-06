# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.sed.groups
# import: ext.tool.sed.avail

_US=$(printf '\037')

test_the_match_and_its_groups_in_fields() {
    ext.tool.sed.groups '([a-z]+)-([0-9]+)' 'x ab-12 y' _o; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq "ab-12${_US}ab${_US}12" "$_o"
}

test_a_pattern_without_a_group_gives_only_the_match() {
    ext.tool.sed.groups 'b+' 'abbbc' _o; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq bbb "$_o"
}

test_a_group_that_took_no_part_is_empty() {
    ext.tool.sed.groups '(a)|(b)' 'b' _o
    assert_eq "b${_US}${_US}b" "$_o"
}

test_an_escaped_paren_is_not_a_group() {
    ext.tool.sed.groups '\(x\)' 'a(x)b' _o; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq '(x)' "$_o"
}

test_no_match_is_status_3_and_clears_outvar() {
    _o=stale
    ext.tool.sed.groups 'z+' 'abc' _o; _rc=$?
    assert_eq 3 "$_rc"; assert_eq '' "$_o"
}

test_an_ere_sed_rejects_is_status_2_and_clears_outvar() {
    _o=stale
    ext.tool.sed.groups 'a(' 'abc' _o 2>/dev/null; _rc=$?
    assert_eq 2 "$_rc"; assert_eq '' "$_o"
}

test_wrong_argument_count_is_status_2() {
    ext.tool.sed.groups a b; _rc=$?
    assert_eq 2 "$_rc"
}

test_missing_sed_is_status_1_and_clears_outvar() {
    mkdir -p "$TEST_DIR/empty"; _o=stale
    _p=$PATH; PATH=$TEST_DIR/empty
    ext.tool.sed.groups 'a' 'a' _o; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"; assert_eq '' "$_o"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 12000 30 "ext.tool.sed.groups '(a)(b)' xaby _o"
}
