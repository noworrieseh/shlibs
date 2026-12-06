# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.getconf

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that runs BODY.  Call it before PATH is changed.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

test_matches_getconf_long_bit() {
    command -v getconf >/dev/null 2>&1 || return 0
    ext.tool.getconf.long_bit v; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq "$(getconf LONG_BIT)" "$v"
}

test_printed_when_there_is_no_outvar() {
    command -v getconf >/dev/null 2>&1 || return 0
    assert_eq "$(getconf LONG_BIT)" "$(ext.tool.getconf.long_bit)"
}

test_the_name_reaches_the_tool() {
    _stub_tool getconf 'printf "%s" "$1"'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.getconf.long_bit v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"; assert_eq LONG_BIT "$v"
}

test_status_1_when_missing_or_silent_and_outvar_cleared() {
    mkdir -p "$TEST_DIR/empty"
    _stub_tool getconf 'exit 1'
    _p=$PATH; v=old
    PATH=$TEST_DIR/empty; ext.tool.getconf.long_bit v; _a=$?
    PATH=$TEST_DIR/bin; v=old; ext.tool.getconf.long_bit v; _b=$?
    PATH=$_p
    assert_eq 11 "$_a$_b"; assert_eq '' "$v"
}

test_status_2_for_bad_arguments_and_no_process() {
    _stub_tool getconf 'echo started > "$0.ran"; echo 64'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.getconf.long_bit v extra; _a=$?
    ext.tool.getconf.long_bit 1bad; _b=$?
    __ext_tool_getconf_getconf LONG_BIT v extra extra2; _c=$?
    PATH=$_p
    assert_eq 222 "$_a$_b$_c"
    [ ! -e "$TEST_DIR/bin/getconf.ran" ] || fail "getconf was started for a bad argument"
}

test_perf() {
    command -v getconf >/dev/null 2>&1 || return 0
    assert_perf 12000 30 'ext.tool.getconf.long_bit t'
}
