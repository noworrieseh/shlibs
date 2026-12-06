# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.rm.remove

test_removes_files_and_with_r_directories() {
    mkdir -p "$TEST_DIR/d/s"; : > "$TEST_DIR/d/s/f"; : > "$TEST_DIR/g"
    ext.tool.rm.remove "$TEST_DIR/g"; _a=$?
    ext.tool.rm.remove -r "$TEST_DIR/d"; _b=$?
    assert_eq 00 "$_a$_b"
    [ ! -e "$TEST_DIR/g" ] && [ ! -e "$TEST_DIR/d" ] || fail "paths still there"
}

test_missing_path_is_fine_a_failing_rm_is_3_no_rm_is_1() {
    ext.tool.rm.remove "$TEST_DIR/none"; _a=$?
    mkdir -p "$TEST_DIR/empty" "$TEST_DIR/bin"; printf '#!/bin/sh\nexit 1\n' > "$TEST_DIR/bin/rm"; chmod +x "$TEST_DIR/bin/rm"
    _p=$PATH
    PATH=$TEST_DIR/bin; ext.tool.rm.remove x; _b=$?
    PATH=$TEST_DIR/empty; ext.tool.rm.remove x; _c=$?
    PATH=$_p
    assert_eq 031 "$_a$_b$_c"
}

test_status_2_for_no_path() {
    ext.tool.rm.remove; _a=$?
    ext.tool.rm.remove -r; _b=$?
    assert_eq 22 "$_a$_b"
}

test_perf() {
    assert_perf 12000 30 'ext.tool.rm.remove "$TEST_DIR/none"'
}
