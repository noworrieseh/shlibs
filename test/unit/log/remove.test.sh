# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: log

setup() { SHLIBS_LOG=; }
teardown() { SHLIBS_LOG=; }

test_removes_every_section_of_it() {
    SHLIBS_LOG="info @a=fd:9 debug @b=fd:8 trace @a net=info @stderr net=warn"
    log.remove a
    assert_eq "info net=warn @b=fd:8 trace" "$SHLIBS_LOG"
    log.loggers v
    assert_eq "stderr b" "$v"
}

test_stops_logging_to_it() {
    SHLIBS_LOG="off @f=file:$TEST_DIR/f.log info"
    log.remove f
    log.info gone
    assert_eq "" "$(cat "$TEST_DIR/f.log" 2>/dev/null)"
}

test_stderr_unknown_and_usage() {
    SHLIBS_LOG="info @a=fd:9"
    assert_rc 1 'log.remove stderr'
    assert_rc 1 'log.remove nope'
    assert_rc 2 'log.remove'
    assert_rc 2 'log.remove a b'
    assert_rc 2 'log.remove bad-name'
    assert_eq "info @a=fd:9" "$SHLIBS_LOG"
}

test_perf() {
    assert_perf 500 200 'SHLIBS_LOG="info @a=fd:9 debug @b=fd:8"; log.remove a'
}
