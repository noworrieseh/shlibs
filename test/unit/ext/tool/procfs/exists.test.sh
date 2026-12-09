# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.procfs.exists

setup() {
    mkdir -p "$TEST_DIR/proc/self" "$TEST_DIR/proc/42"
    printf '1 (bash) S 0 1 1 0\n' > "$TEST_DIR/proc/self/stat"
    __ext_tool_procfs_root=$TEST_DIR/proc
}
teardown() { unset __ext_tool_procfs_root; }

test_a_process_with_a_directory_exists() {
    ext.tool.procfs.exists 42; assert_eq 0 $?
}

test_no_such_process_is_status_3() {
    ext.tool.procfs.exists 99; assert_eq 3 $?
}

test_no_procfs_is_status_1() {
    __ext_tool_procfs_root=$TEST_DIR/none
    ext.tool.procfs.exists 42; assert_eq 1 $?
}

test_status_2_for_the_wrong_argument_count() {
    ext.tool.procfs.exists; _a=$?
    ext.tool.procfs.exists 1 2; _b=$?
    assert_eq 22 "$_a$_b"
}

test_perf() {
    assert_perf 1000 200 'ext.tool.procfs.exists 42'
}
