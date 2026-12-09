# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: proc.sem._holders

setup() { mkdir -p "$TEST_DIR/s.holders"; }

test_records_count_up_and_down() {
    __proc_sem_record "$TEST_DIR/s" 42
    __proc_sem_record "$TEST_DIR/s" 42
    _a=$(ls "$TEST_DIR/s.holders" | tr '\n' ' ')
    __proc_sem_unrecord "$TEST_DIR/s" 42
    _b=$(ls "$TEST_DIR/s.holders" | tr '\n' ' ')
    __proc_sem_unrecord "$TEST_DIR/s" 42
    __proc_sem_unrecord "$TEST_DIR/s" 42
    _c=$(ls "$TEST_DIR/s.holders" | tr '\n' ' ')
    assert_eq '42.1 42.2 |42.1 |' "$_a|$_b|$_c"
}

test_giveback_with_no_records_does_nothing() {
    __proc_sem_giveback "$TEST_DIR/s"; _a=$?
    __proc_sem_giveback "$TEST_DIR/none"; _b=$?
    assert_eq 00 "$_a$_b"
}

test_perf() {
    assert_perf 500 200 '__proc_sem_giveback "$TEST_DIR/s"'
}
