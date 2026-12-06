# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.sleep.sleep

test_waits_and_is_status_0() {
    ext.tool.sleep.sleep 0; assert_eq 0 $?
}

test_a_failing_sleep_is_status_3_and_a_missing_one_status_1() {
    mkdir -p "$TEST_DIR/empty" "$TEST_DIR/bin"; printf '#!/bin/sh\nexit 1\n' > "$TEST_DIR/bin/sleep"; chmod +x "$TEST_DIR/bin/sleep"
    _p=$PATH
    PATH=$TEST_DIR/bin; ext.tool.sleep.sleep 1; _a=$?
    PATH=$TEST_DIR/empty; ext.tool.sleep.sleep 1; _b=$?
    PATH=$_p
    assert_eq 31 "$_a$_b"
}

test_status_2_for_a_wrong_argument_count() {
    ext.tool.sleep.sleep; assert_eq 2 $?
}

test_perf() {
    assert_perf 12000 30 'ext.tool.sleep.sleep 0'
}
