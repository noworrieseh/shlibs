# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.sys

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that runs BODY.  Call it before PATH is changed.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf "#!/bin/sh\n%s\n" "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

test_matches_getconf_long_bit() {
    ext.sys.long_bit v; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq "$(getconf LONG_BIT)" "$v"
}

test_printed_when_there_is_no_outvar() {
    assert_eq "$(getconf LONG_BIT)" "$(ext.sys.long_bit)"
}

test_status_2_for_bad_arguments_bad_setting_and_no_process() {
    _stub_tool getconf 'echo started > "$0.ran"; echo 64'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.sys.long_bit 1bad; _a=$?
    ext.sys.long_bit v extra; _b=$?
    local SHLIBS_CFG_ext_sys_long_bit='bad tool'
    ext.sys.long_bit t; _c=$?
    PATH=$_p
    assert_eq 222 "$_a$_b$_c"
    [ ! -e "$TEST_DIR/bin/getconf.ran" ] || fail "getconf was started for a bad argument or setting"
}

test_status_3_when_no_provider_can_answer() {
    _stub_tool getconf 'exit 1'; _stub_tool python3 'exit 1'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    local SHLIBS_CFG_ext_sys_long_bit
    SHLIBS_CFG_ext_sys_long_bit=getconf
    v=old
    ext.sys.long_bit v; _a=$?
    SHLIBS_CFG_ext_sys_long_bit='getconf python3'
    v=old
    ext.sys.long_bit v; _b=$?
    PATH=$_p
    assert_eq 33 "$_a$_b"; assert_eq '' "$v"
}

test_perf() {
    assert_perf 12000 30 'ext.sys.long_bit t'
}
