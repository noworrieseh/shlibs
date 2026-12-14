# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.ps.state

# _stub_ps BODY: an executable $TEST_DIR/bin/ps
_stub_ps() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$1" > "$TEST_DIR/bin/ps"
    chmod +x "$TEST_DIR/bin/ps"
}

test_this_shell_is_running_or_sleeping() {
    ext.tool.ps.state $$ v; _rc=$?
    assert_eq 0 "$_rc"
    case $v in [RSU]) ;; *) fail "state $v" ;; esac
}

test_the_first_letter_after_the_blanks() {
    _stub_ps 'echo "  Zs+  "'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.tool.ps.state 1 v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"; assert_eq Z "$v"
}

test_no_such_process_is_status_3_and_outvar_cleared() {
    v=old
    ext.tool.ps.state 99999999 v; _rc=$?
    assert_eq 3 "$_rc"; assert_eq '' "$v"
}

test_status_1_when_missing() {
    mkdir -p "$TEST_DIR/empty"
    _p=$PATH; PATH=$TEST_DIR/empty; v=old
    ext.tool.ps.state $$ v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"; assert_eq '' "$v"
}

test_status_2_for_the_wrong_argument_count() {
    ext.tool.ps.state $$; assert_eq 2 $?
}

test_perf() {
    assert_perf 12000 30 'ext.tool.ps.state $$ t'
}
