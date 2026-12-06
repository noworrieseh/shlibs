# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.chmod.chmod

test_changes_the_mode() {
    : > "$TEST_DIR/f"
    ext.tool.chmod.chmod 600 "$TEST_DIR/f"; _rc=$?
    assert_eq 0 "$_rc"
    [ "$(ls -l "$TEST_DIR/f" | cut -c1-10)" = "-rw-------" ] || fail "mode not changed"
}

test_a_failing_chmod_is_3_no_chmod_is_1() {
    ext.tool.chmod.chmod 600 "$TEST_DIR/none" 2>/dev/null; _a=$?
    mkdir -p "$TEST_DIR/empty"; _p=$PATH; PATH=$TEST_DIR/empty
    ext.tool.chmod.chmod 600 x; _b=$?
    PATH=$_p
    assert_eq 31 "$_a$_b"
}

test_status_2_for_no_file() {
    ext.tool.chmod.chmod 600; assert_eq 2 $?
}

test_perf() {
    : > "$TEST_DIR/p"
    assert_perf 12000 30 'ext.tool.chmod.chmod 644 "$TEST_DIR/p"'
}
