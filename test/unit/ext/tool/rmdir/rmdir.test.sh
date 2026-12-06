# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.rmdir.rmdir

test_removes_an_empty_directory_and_not_a_full_one() {
    mkdir -p "$TEST_DIR/e" "$TEST_DIR/f"; : > "$TEST_DIR/f/x"
    ext.tool.rmdir.rmdir "$TEST_DIR/e"; _a=$?
    ext.tool.rmdir.rmdir "$TEST_DIR/f" 2>/dev/null; _b=$?
    assert_eq 03 "$_a$_b"
}

test_no_rmdir_is_1() {
    mkdir -p "$TEST_DIR/empty"; _p=$PATH; PATH=$TEST_DIR/empty
    ext.tool.rmdir.rmdir x; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
}

test_status_2_for_no_dir() {
    ext.tool.rmdir.rmdir; assert_eq 2 $?
}

test_perf() {
    assert_perf 12000 30 'ext.tool.rmdir.rmdir "$TEST_DIR/none" 2>/dev/null'
}
