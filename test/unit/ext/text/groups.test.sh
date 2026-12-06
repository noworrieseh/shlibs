# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.text.groups

_US=$(printf '\037')

test_the_match_and_its_groups() {
    ext.text.groups '([a-z]+)-([0-9]+)' 'x ab-12 y' _o; _rc=$?
    assert_eq 0 "$_rc"; assert_eq "ab-12${_US}ab${_US}12" "$_o"
}

test_prints_without_outvar() {
    _o=$(ext.text.groups 'b+' 'abbbc')
    assert_eq bbb "$_o"
}

test_no_match_is_1_and_clears() {
    _o=stale
    ext.text.groups 'z' 'abc' _o; _rc=$?
    assert_eq 1 "$_rc"; assert_eq '' "$_o"
}

test_a_bad_ere_or_empty_ere_is_status_2() {
    ext.text.groups 'a(' 'abc' _o 2>/dev/null; _a=$?
    ext.text.groups '' 'abc' _o; _b=$?
    assert_eq 2 "$_a"; assert_eq 2 "$_b"
}

test_bad_arguments_start_nothing() {
    mkdir -p "$TEST_DIR/bin"; printf '#!/bin/sh\necho started > "$0.ran"\n' > "$TEST_DIR/bin/sed"; chmod +x "$TEST_DIR/bin/sed"
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.text.groups a; _a=$?
    ext.text.groups a b 'bad name'; _b=$?
    PATH=$_p
    assert_eq 2 "$_a"; assert_eq 2 "$_b"
    [ ! -e "$TEST_DIR/bin/sed.ran" ] || fail "sed was started for a bad argument"
}

test_no_tool_is_status_3() {
    mkdir -p "$TEST_DIR/empty"; _o=stale
    _p=$PATH; PATH=$TEST_DIR/empty
    ext.text.groups a a _o; _rc=$?
    PATH=$_p
    assert_eq 3 "$_rc"; assert_eq '' "$_o"
}

test_perf() {
    assert_perf 12000 30 "ext.text.groups '(a)(b)' xaby _o"
}
