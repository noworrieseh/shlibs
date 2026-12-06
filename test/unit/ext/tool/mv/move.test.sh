# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.mv.move

test_renames_and_replaces() {
    printf one > "$TEST_DIR/a"; printf two > "$TEST_DIR/b"
    ext.tool.mv.move "$TEST_DIR/a" "$TEST_DIR/b"; _rc=$?
    assert_eq 0 "$_rc"; assert_eq one "$(cat "$TEST_DIR/b")"
    [ ! -e "$TEST_DIR/a" ] || fail "source still there"
}

test_a_failing_mv_is_3_no_mv_is_1() {
    ext.tool.mv.move "$TEST_DIR/none" "$TEST_DIR/x" 2>/dev/null; _a=$?
    mkdir -p "$TEST_DIR/empty"; _p=$PATH; PATH=$TEST_DIR/empty
    ext.tool.mv.move a b; _b=$?
    PATH=$_p
    assert_eq 31 "$_a$_b"
}

test_status_2_for_a_wrong_argument_count() {
    ext.tool.mv.move a; assert_eq 2 $?
}

test_perf() {
    : > "$TEST_DIR/p"
    assert_perf 12000 30 'ext.tool.mv.move "$TEST_DIR/p" "$TEST_DIR/p2"; ext.tool.mv.move "$TEST_DIR/p2" "$TEST_DIR/p"'
}
