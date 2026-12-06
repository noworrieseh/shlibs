# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.uname

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that runs BODY.  Call it before PATH is changed.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

test_each_question_matches_uname() {
    command -v uname >/dev/null 2>&1 || return 0
    ext.tool.uname.system_name v; assert_eq "$(uname -s)" "$v"
    ext.tool.uname.machine v; assert_eq "$(uname -m)" "$v"
    ext.tool.uname.node_name v; assert_eq "$(uname -n)" "$v"
    ext.tool.uname.release v; assert_eq "$(uname -r)" "$v"
}

test_printed_when_there_is_no_outvar() {
    command -v uname >/dev/null 2>&1 || return 0
    assert_eq "$(uname -s)" "$(ext.tool.uname.system_name)"
}

test_status_1_when_missing_or_silent_and_outvar_cleared() {
    mkdir -p "$TEST_DIR/empty"
    _stub_tool uname 'exit 1'
    _p=$PATH; v=old
    PATH=$TEST_DIR/empty; ext.tool.uname.system_name v; _a=$?
    PATH=$TEST_DIR/bin; v=old; ext.tool.uname.system_name v; _b=$?
    PATH=$_p
    assert_eq 11 "$_a$_b"; assert_eq '' "$v"
}

test_status_2_for_bad_arguments_and_no_process() {
    _stub_tool uname 'echo started > "$0.ran"; echo Linux'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.uname.machine v extra; _a=$?
    __ext_tool_uname_field not_a_field v; _b=$?
    ext.tool.uname.release 1bad; _c=$?
    __ext_tool_uname_field system_name v extra extra2; _d=$?
    PATH=$_p
    assert_eq 2222 "$_a$_b$_c$_d"
    [ ! -e "$TEST_DIR/bin/uname.ran" ] || fail "uname was started for a bad argument"
}

test_perf() {
    command -v uname >/dev/null 2>&1 || return 0
    assert_perf 12000 30 'ext.tool.uname.machine t'
}
