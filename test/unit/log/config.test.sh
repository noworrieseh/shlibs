# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: log

setup() { SHLIBS_LOG=; SHLIBS_DEBUG=0; }
teardown() { SHLIBS_LOG=; SHLIBS_DEBUG=0; }

test_entries_in_order() {
    SHLIBS_LOG="info net=debug @f=fd:9 trace crypto=off @stderr data.array=warn"
    log.config stderr v; assert_eq "info net=debug data.array=warn" "$v"
    log.config f v; assert_eq "trace crypto=off" "$v"
}

test_empty_and_bad_entries() {
    SHLIBS_LOG="@f=fd:9 loud net=nope"
    log.config f v 2>/dev/null
    assert_eq "" "$v"
    assert_rc 0 'log.config f v 2>/dev/null'
}

test_shlibs_debug_is_not_an_entry() {
    SHLIBS_DEBUG=1
    SHLIBS_LOG=info
    assert_out info 'log.config stderr'
}

test_unknown_and_usage() {
    assert_rc 1 'log.config nope'
    assert_rc 2 'log.config'
    assert_rc 2 'log.config stderr 1bad'
}

test_perf() {
    SHLIBS_LOG="info @a=fd:9 debug net=trace"
    assert_perf 100 500 'log.config a v'
}
