# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.python3.resub

_have() { command -v python3 >/dev/null 2>&1; }

test_every_match_is_replaced() {
    _have || return 0
    ext.tool.python3.resub 'a+' '-' 'xaay a' _o; _rc=$?
    assert_eq 0 "$_rc"; assert_eq 'x-y -' "$_o"
}

test_ampersand_and_numbered_groups() {
    _have || return 0
    ext.tool.python3.resub '([a-z]+)-([0-9]+)' '<&|\2\1>' 'ab-12' _o
    assert_eq '<ab-12|12ab>' "$_o"
}

test_escaped_ampersand_and_backslash_are_themselves() {
    _have || return 0
    ext.tool.python3.resub 'b' '\&\\' 'abc' _o
    assert_eq 'a&\c' "$_o"
}

test_no_match_gives_the_text_unchanged() {
    _have || return 0
    ext.tool.python3.resub 'z' '-' 'abc' _o; _rc=$?
    assert_eq 0 "$_rc"; assert_eq abc "$_o"
}

test_a_reference_to_a_missing_group_is_status_2() {
    _have || return 0
    _o=stale
    ext.tool.python3.resub '(a)' '\2' 'a' _o; _rc=$?
    assert_eq 2 "$_rc"; assert_eq '' "$_o"
}

test_an_ere_the_tool_cannot_compile_is_status_2() {
    _have || return 0
    ext.tool.python3.resub 'a(' x abc _o; _rc=$?
    assert_eq 2 "$_rc"
}

test_outside_the_subset_is_status_1_and_clears_outvar() {
    _have || return 0
    for _re in 'a|b' '(ab)*' '\d' 'b*' '^' 'x?'; do
        _o=stale
        ext.tool.python3.resub "$_re" '-' 'abc' _o; _rc=$?
        assert_eq 1 "$_rc"; assert_eq '' "$_o"
    done
    ext.tool.python3.resub 'b' '\n' 'abc' _o; _rc=$?
    assert_eq 1 "$_rc"
    ext.tool.python3.resub 'b' '\0' 'abc' _o; _rc=$?
    assert_eq 1 "$_rc"
}

test_status_1_without_the_tool() {
    mkdir -p "$TEST_DIR/empty"
    _p=$PATH; PATH=$TEST_DIR/empty
    ext.tool.python3.resub a b c _o; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
}

test_perf() {
    _have || return 0
    assert_perf 40000 20 "ext.tool.python3.resub b - abc _o"
}
