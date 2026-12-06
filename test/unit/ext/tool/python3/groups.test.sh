# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.python3.groups

_US=$(printf '\037')
_have() { command -v python3 >/dev/null 2>&1; }

test_the_match_and_its_groups_in_fields() {
    _have || return 0
    ext.tool.python3.groups '([a-z]+)-([0-9]+)' 'x ab-12 y' _o; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq "ab-12${_US}ab${_US}12" "$_o"
}

test_a_pattern_without_a_group_gives_only_the_match() {
    _have || return 0
    ext.tool.python3.groups 'b+' 'abbbc' _o
    assert_eq bbb "$_o"
}

test_an_optional_group_that_took_no_part_is_empty() {
    _have || return 0
    ext.tool.python3.groups 'a(x)?b' 'ab' _o; _rc=$?
    assert_eq 1 "$_rc"
    ext.tool.python3.groups 'a(x)b|' 'ab' _o; _rc=$?
    assert_eq 1 "$_rc"
}

test_an_escaped_paren_is_not_a_group() {
    _have || return 0
    ext.tool.python3.groups '\(x\)' 'a(x)b' _o
    assert_eq '(x)' "$_o"
}

test_an_interval_is_taken() {
    _have || return 0
    ext.tool.python3.groups '([0-9]{2,3})x' 'a1234x' _o
    assert_eq "234x${_US}234" "$_o"
}

test_only_nine_groups_come_back() {
    _have || return 0
    ext.tool.python3.groups '(a)(b)(c)(d)(e)(f)(g)(h)(i)(j)' 'abcdefghij' _o
    assert_eq "abcdefghij${_US}a${_US}b${_US}c${_US}d${_US}e${_US}f${_US}g${_US}h${_US}i" "$_o"
}

test_no_match_is_status_3_and_clears_outvar() {
    _have || return 0
    _o=stale
    ext.tool.python3.groups 'z+' 'abc' _o; _rc=$?
    assert_eq 3 "$_rc"; assert_eq '' "$_o"
}

test_an_ere_the_tool_cannot_compile_is_status_2() {
    _have || return 0
    _o=stale
    ext.tool.python3.groups 'a(' 'abc' _o; _rc=$?
    assert_eq 2 "$_rc"; assert_eq '' "$_o"
}

test_outside_the_subset_is_status_1_and_clears_outvar() {
    _have || return 0
    for _re in 'a|b' '(ab)*' '\d' 'a+?' '[\]' 'a{x}' '()' ; do
        _o=stale
        ext.tool.python3.groups "$_re" 'ab' _o; _rc=$?
        assert_eq 1 "$_rc"; assert_eq '' "$_o"
    done
    _o=stale
    ext.tool.python3.groups 'a' "$(printf 'a\nb')" _o; _rc=$?
    assert_eq 1 "$_rc"
    ext.tool.python3.groups 'é' 'é' _o; _rc=$?
    assert_eq 1 "$_rc"
}

test_an_empty_ere_is_status_2() {
    _have || return 0
    ext.tool.python3.groups '' a _o; _rc=$?
    assert_eq 2 "$_rc"
}

test_status_1_without_the_tool_and_outvar_cleared() {
    mkdir -p "$TEST_DIR/empty"; _o=stale
    _p=$PATH; PATH=$TEST_DIR/empty
    ext.tool.python3.groups a a _o; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"; assert_eq '' "$_o"
}

test_status_2_for_the_wrong_argument_count() {
    ext.tool.python3.groups a b; _rc=$?
    assert_eq 2 "$_rc"
}

test_perf() {
    _have || return 0
    assert_perf 40000 20 "ext.tool.python3.groups '(a)(b)' xaby _o"
}
