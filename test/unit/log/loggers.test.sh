# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: log

setup() { SHLIBS_LOG=; }
teardown() { SHLIBS_LOG=; }

test_only_stderr_by_default() {
    assert_out stderr 'log.loggers'
}

test_in_order_of_definition() {
    SHLIBS_LOG="info @b=fd:9 @a=stderr debug @b"
    log.loggers v
    assert_eq "stderr b a" "$v"
}

test_bad_sections_are_not_loggers() {
    SHLIBS_LOG="@x=Bad:1 @y"
    log.loggers v 2>/dev/null
    assert_eq stderr "$v"
}

test_usage() {
    assert_rc 2 'log.loggers 1bad'
    assert_rc 2 'log.loggers a b'
}

test_perf() {
    SHLIBS_LOG="@a=fd:9 @b=fd:8"
    assert_perf 100 500 'log.loggers v' 'three loggers'
}
