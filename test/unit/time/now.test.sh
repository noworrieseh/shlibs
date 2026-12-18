# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: time.now

test_prints_microseconds() {
    run 'time.now'
    assert_eq 0 "$RC"
    assert_match "$OUTL" '^[0-9]{16,}$'
}

test_into_variable() {
    time.now t
    assert_match "$t" '^[0-9]{16,}$'
}

test_agrees_with_date() {
    time.now t
    _s=$(date +%s)
    _d=$(( _s - t / 1000000 ))
    [ "$_d" -ge 0 ] && [ "$_d" -le 2 ] || fail "time.now says $t, date +%s says $_s"
}

test_has_sub_second_resolution() {
    time.now a
    _i=0
    while [ "$_i" -lt 1000 ]; do
        time.now b
        [ "$b" != "$a" ] && break
        _i=$((_i + 1))
    done
    [ "$b" -gt "$a" ] || fail "the clock did not move in 1000 readings ($a)"
    [ $(( b - a )) -lt 1000000 ] || fail "first tick was $(( b - a )) us: whole seconds only?"
}

test_never_goes_back() {
    time.now a; time.now b; time.now c
    [ "$a" -le "$b" ] && [ "$b" -le "$c" ] || fail "readings went back: $a $b $c"
}

test_bad_variable_name() {
    assert_rc 2 'time.now 1bad'
    assert_rc 2 'time.now "a-b"'
}

# The portable default only (bash and zsh read a clock variable and start no process): the tools
# are stubs in $TEST_DIR/bin, and PATH is limited to that directory while time.now runs.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

test_default_uses_the_microseconds_of_ext_time() {
    skip_on "bash zsh ksh" "a clock in the shell (ksh: printf %(%s %N)T), no ext.time" && return 0
    _stub_tool date 'echo 1000000000001000000'
    _p=$PATH; PATH=$TEST_DIR/bin
    time.now v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq 1000000000001000 "$v"
}

test_default_whole_seconds_when_no_tool_has_microseconds() {
    skip_on "bash zsh ksh" "a clock in the shell (ksh: printf %(%s %N)T), no ext.time" && return 0
    # BSD date: no %N, so only +%s works
    _stub_tool date 'case "$1" in +%s) echo 1000000001;; *) echo 1000000000N;; esac'
    _p=$PATH; PATH=$TEST_DIR/bin
    time.now v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_eq 1000000001000000 "$v"
}

test_default_no_tool_at_all() {
    skip_on "bash zsh ksh" "a clock in the shell (ksh: printf %(%s %N)T), no ext.time" && return 0
    v=stale
    _p=$PATH; PATH=/nonexistent
    time.now v; _rc=$?
    _o=$(time.now)
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_empty "$v"
    assert_empty "$_o"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        # portable default: ext.time.now_micro, one date process per call (about 2 ms on macOS)
        bash3|dash) _budget=25000 ;;
        ksh) _budget=250 ;;      # printf %()T in a $(...), no process: about 48 us
        *) _budget=50 ;;         # a clock variable, no process
    esac
    assert_perf "$_budget" 20 'time.now t'
}
