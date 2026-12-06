# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: log

test_appends() {
    log.file "$TEST_DIR/a b.log" one
    log.file "$TEST_DIR/a b.log" two
    assert_eq "one
two" "$(cat "$TEST_DIR/a b.log")"
}

test_failures_are_quiet() {
    run 'log.file "" x'
    assert_eq 1 "$RC"
    run 'log.file "$TEST_DIR/no/dir/x" x'
    assert_ne 0 "$RC"
    assert_empty "$ERR"
}

test_perf() {
    assert_perf 250 200 'log.file "$TEST_DIR/p.log" line'
}
