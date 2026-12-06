# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.cp.fscopy

test_copies_plain_and_with_p() {
    printf data > "$TEST_DIR/a"
    ext.tool.cp.fscopy "$TEST_DIR/a" "$TEST_DIR/b"; _a=$?
    ext.tool.cp.fscopy -p "$TEST_DIR/a" "$TEST_DIR/c"; _b=$?
    assert_eq 00 "$_a$_b"; assert_eq data "$(cat "$TEST_DIR/c")"
}

test_a_failing_cp_is_3_no_cp_is_1() {
    ext.tool.cp.fscopy "$TEST_DIR/none" "$TEST_DIR/x" 2>/dev/null; _a=$?
    mkdir -p "$TEST_DIR/empty"; _p=$PATH; PATH=$TEST_DIR/empty
    ext.tool.cp.fscopy a b; _b=$?
    PATH=$_p
    assert_eq 31 "$_a$_b"
}

test_status_2_for_a_wrong_argument_count() {
    ext.tool.cp.fscopy a; _a=$?
    ext.tool.cp.fscopy -p a; _b=$?
    assert_eq 22 "$_a$_b"
}

test_perf() {
    : > "$TEST_DIR/p"
    assert_perf 12000 30 'ext.tool.cp.fscopy "$TEST_DIR/p" "$TEST_DIR/q"'
}
