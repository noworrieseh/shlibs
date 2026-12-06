# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: log

teardown() { exec 9>&-; }

test_writes_to_the_descriptor() {
    exec 9>"$TEST_DIR/fd.log"
    log.fd 9 hello
    assert_eq hello "$(cat "$TEST_DIR/fd.log")"
}

test_failures_are_quiet() {
    run 'log.fd x line'
    assert_eq 1 "$RC"
    run 'log.fd 9 line'
    assert_ne 0 "$RC"
    assert_empty "$ERR"
}

test_perf() {
    exec 9>/dev/null
    assert_perf 100 500 'log.fd 9 line'
}
