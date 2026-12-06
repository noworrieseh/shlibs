# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.python3

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that runs BODY.  Call it before PATH is changed.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

_have() { command -v python3 >/dev/null 2>&1 && command -v uname >/dev/null 2>&1; }

test_each_question_matches_uname() {
    _have || return 0
    ext.tool.python3.system_name v; assert_eq "$(uname -s)" "$v"
    ext.tool.python3.machine v; assert_eq "$(uname -m)" "$v"
    ext.tool.python3.node_name v; assert_eq "$(uname -n)" "$v"
    ext.tool.python3.release v; assert_eq "$(uname -r)" "$v"
}

test_printed_when_there_is_no_outvar() {
    _have || return 0
    assert_eq "$(uname -s)" "$(ext.tool.python3.system_name)"
}

test_status_1_when_missing_or_silent_and_outvar_cleared() {
    mkdir -p "$TEST_DIR/empty"
    _stub_tool python3 'exit 1'
    _p=$PATH; v=old
    PATH=$TEST_DIR/empty; ext.tool.python3.system_name v; _a=$?
    PATH=$TEST_DIR/bin; v=old; ext.tool.python3.machine v; _b=$?
    PATH=$_p
    assert_eq 11 "$_a$_b"; assert_eq '' "$v"
}

test_status_2_for_bad_arguments_and_no_process() {
    _stub_tool python3 'echo started > "$0.ran"; echo Linux'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.python3.node_name v extra; _a=$?
    __ext_tool_python3_uname_field not_a_field v; _b=$?
    ext.tool.python3.release 1bad; _c=$?
    __ext_tool_python3_uname_field system_name v extra extra2; _d=$?
    PATH=$_p
    assert_eq 2222 "$_a$_b$_c$_d"
    [ ! -e "$TEST_DIR/bin/python3.ran" ] || fail "python3 was started for a bad argument"
}

test_perf() {
    _have || return 0
    assert_perf 60000 20 'ext.tool.python3.system_name _o'
}
