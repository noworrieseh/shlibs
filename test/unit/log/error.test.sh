# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: log

setup() { SHLIBS_LOG=; SHLIBS_DEBUG=0; }
teardown() { SHLIBS_LOG=; SHLIBS_DEBUG=0; }

# which SHLIBS_LOG levels print it: off error warn info debug trace -> n y y y y y
test_levels() {
    local l want
    set -- n y y y y y
    for l in off error warn info debug trace; do
        want=$1; shift
        SHLIBS_LOG=$l
        run 'log.error hello world'
        assert_empty "$OUT" "nothing on stdout at $l"
        if [ "$want" = y ]; then
            assert_contains "$ERR" "ERROR" "prints at $l"
            assert_contains "$ERR" "hello world" "message at $l"
        else
            assert_empty "$ERR" "silent at $l"
        fi
    done
}

# no SHLIBS_LOG: the default is warn
test_default_is_warn() {
    unset SHLIBS_LOG
    run 'log.error hello'
    set -- n y y y y y
    if [ "$3" = y ]; then assert_contains "$ERR" "ERROR"; else assert_empty "$ERR"; fi
}

# SHLIBS_DEBUG=1 raises the default to at least debug
test_shlibs_debug() {
    SHLIBS_DEBUG=1
    SHLIBS_LOG=off
    run 'log.error hello'
    if [ y = y ]; then assert_contains "$ERR" "ERROR"; else assert_empty "$ERR"; fi
}

# a changed SHLIBS_LOG is picked up on the next call
test_change_is_seen() {
    SHLIBS_LOG=off
    run 'log.error one'
    assert_empty "$ERR"
    SHLIBS_LOG=trace
    run 'log.error two'
    assert_contains "$ERR" "two"
}

# a log line keeps the caller's status, printed or not
test_keeps_status() {
    SHLIBS_LOG=trace
    assert_rc 3 '(exit 3); log.error x 2>/dev/null'
    SHLIBS_LOG=off
    assert_rc 3 '(exit 3); log.error x'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    SHLIBS_LOG=off
    assert_perf 50 1000 'log.error hello' 'silent'
    # zsh names eval'd code "(eval)", which is not cached: this is the uncached path there
    SHLIBS_LOG="off net.tls=trace data.array=info"
    log.error warm-up
    assert_perf 250 1000 'log.error hello' 'silent, rules for other libraries'
    SHLIBS_LOG=trace
    assert_perf 250 500 'log.error hello 2>/dev/null' 'printed'
}
