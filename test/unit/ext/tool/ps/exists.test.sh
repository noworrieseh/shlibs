# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.ps.exists

test_this_shell_exists_and_a_huge_id_does_not() {
    ext.tool.ps.exists $$; _a=$?
    ext.tool.ps.exists 99999999; _b=$?
    assert_eq 03 "$_a$_b"
}

test_status_1_when_missing() {
    mkdir -p "$TEST_DIR/empty"
    _p=$PATH; PATH=$TEST_DIR/empty
    ext.tool.ps.exists $$; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
}

test_status_2_for_a_wrong_argument_count() {
    ext.tool.ps.exists; assert_eq 2 $?
}

test_perf() {
    assert_perf 12000 30 'ext.tool.ps.exists $$'
}
