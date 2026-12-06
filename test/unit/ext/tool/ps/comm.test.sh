# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.ps.comm

test_this_shell_has_a_name() {
    ext.tool.ps.comm $$ v; _rc=$?
    assert_eq 0 "$_rc"
    [ -n "$v" ] || fail "empty command name"
}

test_no_such_process_is_status_3_and_outvar_cleared() {
    v=old
    ext.tool.ps.comm 99999999 v; _rc=$?
    assert_eq 3 "$_rc"; assert_eq '' "$v"
}

test_status_1_when_missing() {
    mkdir -p "$TEST_DIR/empty"
    _p=$PATH; PATH=$TEST_DIR/empty; v=old
    ext.tool.ps.comm $$ v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"; assert_eq '' "$v"
}

test_perf() {
    assert_perf 12000 30 'ext.tool.ps.comm $$ t'
}
