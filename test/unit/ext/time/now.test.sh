# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.time.now
# import: ext.time.now_sec

# ext.time.now is an alias of ext.time.now_sec, not a precision-dispatching function.  The stubs say which
# tool answered; PATH is limited to the stub directory while the functions run and restored before assertions.

_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

test_now_and_now_sec_ask_the_same_question() {
    _stub_tool date 'echo 1000000001'
    _stub_tool perl 'exit 1'
    _stub_tool python3 'exit 1'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.now v; _a=$?
    ext.time.now_sec w; _b=$?
    PATH=$_p
    assert_eq 00 "$_a$_b"
    assert_eq 1000000001 "$v"
    assert_eq "$v" "$w"
}

test_now_uses_the_now_sec_setting() {
    _stub_tool date 'echo 1000000001'
    _stub_tool perl 'echo 1000000003'
    _stub_tool python3 'exit 1'
    local SHLIBS_CFG_ext_time_now_sec='perl date python3'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.now v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq 1000000003 "$v"
}

test_prints_seconds_without_an_outvar() {
    run 'ext.time.now'
    assert_eq 0 "$RC"
    assert_match "$OUTL" '^[0-9]{9,}$'
}

test_bad_arguments_are_status_2() {
    assert_rc 2 'ext.time.now 1bad'
    assert_rc 2 'ext.time.now a b'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 25000 20 'ext.time.now t'   # the same work as ext.time.now_sec: avail check, one date process
}
