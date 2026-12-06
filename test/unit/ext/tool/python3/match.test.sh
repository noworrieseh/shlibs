# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.python3.match

_have() { command -v python3 >/dev/null 2>&1; }

test_the_leftmost_match() {
    _have || return 0
    ext.tool.python3.match 0 'a+b' 'xaaby ab' _o; _rc=$?
    assert_eq 0 "$_rc"; assert_eq aab "$_o"
}

test_ignore_case_keeps_the_texts_own_letters() {
    _have || return 0
    ext.tool.python3.match 1 'ab' 'xABy' _o
    assert_eq AB "$_o"
}

test_an_empty_match_is_a_match() {
    _have || return 0
    ext.tool.python3.match 0 'z*' 'abc' _o; _rc=$?
    assert_eq 0 "$_rc"; assert_eq '' "$_o"
}

test_backslashes_in_the_text_are_not_read_as_escapes() {
    _have || return 0
    ext.tool.python3.match 0 'a.b' 'a\b' _o
    assert_eq 'a\b' "$_o"
}

test_no_match_is_status_3_and_clears() {
    _have || return 0
    _o=stale
    ext.tool.python3.match 0 z abc _o; _rc=$?
    assert_eq 3 "$_rc"; assert_eq '' "$_o"
}

test_an_ere_the_tool_cannot_compile_is_status_2() {
    _have || return 0
    ext.tool.python3.match 0 'a(' abc _o; _rc=$?
    assert_eq 2 "$_rc"
}

test_outside_the_subset_is_status_1() {
    _have || return 0
    for _re in 'a|b' '(ab)+' '\w' 'a*?' ; do
        ext.tool.python3.match 0 "$_re" ab _o; _rc=$?
        assert_eq 1 "$_rc"
    done
}

test_status_1_without_the_tool() {
    mkdir -p "$TEST_DIR/empty"
    _p=$PATH; PATH=$TEST_DIR/empty
    ext.tool.python3.match 0 a a _o; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
}

test_perf() {
    _have || return 0
    assert_perf 40000 20 "ext.tool.python3.match 0 b abc _o"
}
