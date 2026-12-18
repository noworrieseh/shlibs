# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shlibs.log

test_silent_when_debug_is_off() {
    SHLIBS_DEBUG=0
    run 'shlibs.log hello'
    assert_empty "$ERR"
    assert_empty "$OUT"
}

test_writes_to_stderr_when_debug_is_on() {
    SHLIBS_DEBUG=1
    run 'shlibs.log hello world'
    assert_contains "$ERR" "DEBUG"
    assert_contains "$ERR" "hello world"
    assert_empty "$OUT" "nothing on stdout"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    SHLIBS_DEBUG=0
    assert_perf 50 1000 'shlibs.log hello' 'debug off'
}

# the line names the function that called shlibs.log, not shlibs.log's own function
__t_shlibs_log_caller() { shlibs.log "named"; }
test_names_the_real_caller() {
    skip_on "dash ksh" "the portable default does not name the caller (dash and ksh93 have no call stack)" && return 0
    SHLIBS_DEBUG=1
    run '__t_shlibs_log_caller'
    assert_contains "$ERR" "DEBUG __t_shlibs_log_caller: named"
    SHLIBS_DEBUG=0
}

test_keeps_the_callers_status() {
    SHLIBS_DEBUG=0
    assert_rc 3 '(exit 3); shlibs.log x'
}
