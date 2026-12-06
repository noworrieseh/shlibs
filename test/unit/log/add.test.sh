# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: log

setup() { SHLIBS_LOG=; SHLIBS_DEBUG=0; }
teardown() { SHLIBS_LOG=; SHLIBS_DEBUG=0; }

test_appends_a_section() {
    SHLIBS_LOG="info"
    log.add f "file:$TEST_DIR/my logs/f.log" debug net=trace
    assert_eq "info @f=file:$TEST_DIR/my%20logs/f.log debug net=trace" "$SHLIBS_LOG"
    log.target f v
    assert_eq "file:$TEST_DIR/my logs/f.log" "$v"
}

test_logs_to_it() {
    log.add f "file:$TEST_DIR/f.log" info
    log.info added
    assert_contains "$(cat "$TEST_DIR/f.log")" added
}

test_entries_in_one_argument_or_several() {
    log.add a fd:9 "info net=debug"
    log.add b fd:9 info net=debug
    log.config a x; log.config b y
    assert_eq "$x" "$y"
}

test_no_entries_is_warn() {
    log.add f fd:9
    assert_eq "@f=fd:9" "$SHLIBS_LOG"
    assert_out "" 'log.config f'
}

test_percent_is_encoded() {
    log.add f "file:/tmp/100%.log"
    assert_eq "@f=file:/tmp/100%25.log" "$SHLIBS_LOG"
}

test_existing_name() {
    log.add f fd:9
    assert_rc 1 'log.add f fd:8'
    assert_rc 1 'log.add stderr console'
}

test_bad_arguments_change_nothing() {
    SHLIBS_LOG=info
    assert_rc 2 'log.add'
    assert_rc 2 'log.add f'
    assert_rc 2 'log.add bad-name fd:9'
    assert_rc 2 'log.add 9f fd:9'
    assert_rc 2 'log.add f nope:1'
    assert_rc 2 'log.add f nope'
    assert_rc 2 "log.add f 'file:/tmp/a	b'"
    assert_rc 2 'log.add f fd:9 loud'
    assert_rc 2 'log.add f fd:9 a..b=info'
    assert_rc 2 'log.add f fd:9 @g=fd:8'
    assert_eq info "$SHLIBS_LOG"
}

test_local_scopes_it() {
    __t_add_inner() { local SHLIBS_LOG=$SHLIBS_LOG; log.add inner fd:9; log.loggers v; }
    __t_add_inner
    assert_eq "stderr inner" "$v"
    log.loggers v
    assert_eq stderr "$v"
}

test_perf() {
    local n=0
    assert_perf 500 200 'n=$((n+1)); SHLIBS_LOG=info; log.add "f$n" fd:9 debug'
}
