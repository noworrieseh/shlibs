# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.sys

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that runs BODY.  Call it before PATH is changed.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf "#!/bin/sh\n%s\n" "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

test_each_question_matches_uname() {
    ext.sys.system_name v; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq "$(uname -s)" "$v"
    ext.sys.machine v
    assert_eq "$(uname -m)" "$v"
    ext.sys.node_name v
    assert_eq "$(uname -n)" "$v"
    ext.sys.release v
    assert_eq "$(uname -r)" "$v"
}

test_printed_when_there_is_no_outvar() {
    assert_eq "$(uname -s)" "$(ext.sys.system_name)"
}

test_status_2_for_bad_arguments_and_no_process() {
    _stub_tool uname 'echo started > "$0.ran"; echo x'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.sys.system_name 1bad; _a=$?
    ext.sys.machine v extra; _b=$?
    local SHLIBS_CFG_ext_sys_system_name='bad tool'
    local SHLIBS_CFG_ext_sys_node_name='bad tool'
    local SHLIBS_CFG_ext_sys_release='bad tool'
    ext.sys.release t; _c=$?
    PATH=$_p
    assert_eq 222 "$_a$_b$_c"
    [ ! -e "$TEST_DIR/bin/uname.ran" ] || fail "uname was started for a bad argument or setting"
}

test_status_3_when_no_provider_can_answer() {
    _stub_tool uname 'exit 1'; _stub_tool perl 'exit 1'; _stub_tool python3 'exit 1'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    v=old
    ext.sys.machine v; _rc=$?
    PATH=$_p
    assert_eq 3 "$_rc"; assert_eq '' "$v"
}

test_each_field_has_its_own_setting() {
    _stub_tool uname 'echo Native'
    _stub_tool perl 'echo Perl'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.sys.system_name a
    local SHLIBS_CFG_ext_sys_system_name='perl uname'
    ext.sys.system_name b
    ext.sys.machine c
    PATH=$_p
    assert_eq Native "$a"
    assert_eq Perl "$b"
    assert_eq Native "$c"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 12000 30 'ext.sys.machine t'
}
