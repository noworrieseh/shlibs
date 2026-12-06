# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.fs.mkfifo

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that leaves a mark when it is started.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf "#!/bin/sh\necho started > \"\$0.ran\"\n%s\n" "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}
_ran() { [ -e "$TEST_DIR/bin/$1.ran" ]; }

test_makes_named_pipes() {
    ext.fs.mkfifo "$TEST_DIR/p1" "$TEST_DIR/p2"; _rc=$?
    assert_eq 0 "$_rc"
    [ -p "$TEST_DIR/p1" ] && [ -p "$TEST_DIR/p2" ] || fail "no fifo"
}

test_an_existing_path_is_status_1() {
    : > "$TEST_DIR/x"
    ext.fs.mkfifo "$TEST_DIR/x" 2>/dev/null; _rc=$?
    assert_eq 1 "$_rc"
}

test_status_2_and_no_process_for_no_argument() {
    _stub_tool mkfifo 'exit 0'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.fs.mkfifo; _a=$?
    PATH=$_p
    assert_eq 2 "$_a"
    ! _ran mkfifo || fail "mkfifo was started for a bad argument"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 12000 30 'ext.fs.mkfifo "$TEST_DIR/pf" 2>/dev/null'
}
