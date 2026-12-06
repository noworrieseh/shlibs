# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: sys.nproc

test_is_a_positive_number() {
    run 'sys.nproc'
    assert_eq 0 "$RC"
    assert_match "$OUTL" '^[0-9]+$'
    [ "$OUTL" -ge 1 ] || fail "expected at least 1 cpu, got $OUTL"
}

test_into_variable() {
    sys.nproc _v
    assert_eq 0 "$?"
    assert_eq "$(sys.nproc)" "$_v"
}

# A tool that exists but fails must not end the search.
test_falls_through_a_failing_tool() {
    _e=$(sys.nproc)
    getconf() { echo "getconf: no such configuration parameter" >&2; return 64; }
    unset __sys_nproc_v
    sys.nproc _v
    assert_eq 0 "$?"
    assert_eq "$_e" "$_v"
}

test_no_method_gives_1_status_1() {
    # Every provider must decline: the shell functions cover the commands the topic calls by name,
    # python3 is called with `command` (which skips functions), and procfs reads /proc directly.
    getconf() { return 1; }
    nproc()   { return 1; }
    sysctl()  { return 1; }
    grep()    { return 1; }
    __ext_tool_procfs_avail() { return 1; }
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\nexit 1\n' > "$TEST_DIR/bin/python3"
    chmod +x "$TEST_DIR/bin/python3"
    _p=$PATH; PATH=$TEST_DIR/bin
    unset __sys_nproc_v
    sys.nproc _v
    _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_eq 1 "$_v"
}

test_cached() {
    sys.nproc _a
    __sys_nproc_v=99
    sys.nproc _b
    assert_eq 99 "$_b"
}

test_bad_variable_name() {
    assert_rc 2 'sys.nproc 1bad'
    assert_rc 2 'sys.nproc "a-b"'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 100 50 'sys.nproc _v'    # cached: no process
}

# The first call runs getconf(1).
test_perf_first_call() {
    assert_perf 10000 10 'unset __sys_nproc_v; sys.nproc _v'
}
