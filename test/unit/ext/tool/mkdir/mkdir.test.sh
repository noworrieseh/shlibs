# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.mkdir.mkdir

test_creates_with_p_and_m() {
    ext.tool.mkdir.mkdir -p -m 700 "$TEST_DIR/a/b"; _rc=$?
    assert_eq 0 "$_rc"; [ -d "$TEST_DIR/a/b" ] || fail "not created"
}

test_an_existing_directory_without_p_is_3_with_p_is_0() {
    mkdir -p "$TEST_DIR/d"
    ext.tool.mkdir.mkdir "$TEST_DIR/d" 2>/dev/null; _a=$?
    ext.tool.mkdir.mkdir -p "$TEST_DIR/d"; _b=$?
    assert_eq 30 "$_a$_b"
}

test_no_mkdir_is_1() {
    mkdir -p "$TEST_DIR/empty"; _p=$PATH; PATH=$TEST_DIR/empty
    ext.tool.mkdir.mkdir x; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
}

test_status_2_for_no_dir() {
    ext.tool.mkdir.mkdir; _a=$?
    ext.tool.mkdir.mkdir -p; _b=$?
    assert_eq 22 "$_a$_b"
}

test_perf() {
    assert_perf 12000 30 'ext.tool.mkdir.mkdir -p "$TEST_DIR/pp"'
}
