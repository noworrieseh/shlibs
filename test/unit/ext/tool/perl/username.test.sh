# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.perl.username

_have() { command -v perl >/dev/null 2>&1 && command -v id >/dev/null 2>&1; }

test_matches_id() {
    _have || return 0
    ext.tool.perl.username _o; _rc=$?
    assert_eq 0 "$_rc"; assert_eq "$(id -un)" "$_o"
}

test_status_1_without_the_tool_and_outvar_cleared() {
    mkdir -p "$TEST_DIR/empty"; _o=stale
    _p=$PATH; PATH=$TEST_DIR/empty
    ext.tool.perl.username _o; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"; assert_eq '' "$_o"
}

test_status_1_when_the_tool_says_nothing() {
    mkdir -p "$TEST_DIR/bin"; printf '#!/bin/sh\nexit 0\n' > "$TEST_DIR/bin/perl"; chmod +x "$TEST_DIR/bin/perl"
    _o=stale; _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.perl.username _o; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"; assert_eq '' "$_o"
}

test_status_2_for_the_wrong_argument_count() {
    ext.tool.perl.username; _rc=$?
    assert_eq 2 "$_rc"
}

test_perf() {
    _have || return 0
    assert_perf 40000 20 'ext.tool.perl.username _o'
}
