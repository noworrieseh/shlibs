# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: log

setup() { SHLIBS_LOG=; SHLIBS_DEBUG=0; }
teardown() { SHLIBS_LOG=; SHLIBS_DEBUG=0; }

test_replaces_entries() {
    SHLIBS_LOG="info @a=fd:9 debug @a net=info"
    log.configure a warn crypto=trace
    assert_eq "info @a=fd:9 warn crypto=trace" "$SHLIBS_LOG"
}

test_stderr() {
    SHLIBS_LOG="info net=debug @a=file:$TEST_DIR/a.log trace"
    log.configure stderr off
    assert_eq "off @a=file:$TEST_DIR/a.log trace" "$SHLIBS_LOG"
    run 'log.warn quiet'
    assert_empty "$ERR"
}

test_no_entries_is_warn() {
    SHLIBS_LOG="debug"
    log.configure stderr
    assert_eq "" "$SHLIBS_LOG"
    run 'log.info hidden; log.warn shown'
    assert_contains "$ERR" shown
    case $ERR in *hidden*) fail "default should be warn: $ERR" ;; esac
}

test_unknown_and_usage() {
    SHLIBS_LOG=info
    assert_rc 1 'log.configure nope info'
    assert_rc 2 'log.configure'
    assert_rc 2 'log.configure stderr loud'
    assert_rc 2 'log.configure bad-name info'
    assert_eq info "$SHLIBS_LOG"
}

test_perf() {
    assert_perf 500 200 'SHLIBS_LOG="info @a=fd:9 debug"; log.configure a trace net=off'
}
