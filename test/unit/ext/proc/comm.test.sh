# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.proc.comm

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that leaves a mark when it is started.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf "#!/bin/sh\necho started > \"\$0.ran\"\n%s\n" "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}
_ran() { [ -e "$TEST_DIR/bin/$1.ran" ]; }

test_the_name_of_this_shell() {
    ext.proc.comm "$$" v; _rc=$?
    assert_eq 0 "$_rc"
    [ -n "$v" ] || fail "empty"
    case $v in -*) fail "leading hyphen kept: $v" ;; esac
    assert_eq "$v" "$(ext.proc.comm "$$")"
}

test_the_leading_hyphen_of_a_login_shell_is_dropped() {
    local SHLIBS_CFG_ext_proc_comm=ps   # the ps stub below; procfs would answer first on Linux
    _stub_tool ps 'echo "-bash"'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.proc.comm 1 v
    PATH=$_p
    assert_eq bash "$v"
}

test_a_process_that_is_not_there_is_status_1_and_outvar_cleared() {
    v=old
    ext.proc.comm 99999999 v; _rc=$?
    assert_eq 1 "$_rc"
    assert_eq '' "$v"
}

test_status_2_and_no_process_for_bad_arguments() {
    local SHLIBS_CFG_ext_proc_comm=ps
    _stub_tool ps 'echo x'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.proc.comm; _a=$?
    ext.proc.comm 1x; _b=$?
    ext.proc.comm 1 1bad; _c=$?
    ext.proc.comm 1 v extra; _d=$?
    PATH=$_p
    assert_eq 2222 "$_a$_b$_c$_d"
    ! _ran ps || fail "ps was started for a bad argument"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 15000 30 'ext.proc.comm "$$" t'
}
