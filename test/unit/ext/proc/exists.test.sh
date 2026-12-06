# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.proc.exists

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that leaves a mark when it is started.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf "#!/bin/sh\necho started > \"\$0.ran\"\n%s\n" "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}
_ran() { [ -e "$TEST_DIR/bin/$1.ran" ]; }

test_this_shell_exists() {
    ext.proc.exists "$$"; _rc=$?
    assert_eq 0 "$_rc"
}

test_a_process_that_is_not_there_is_status_1() {
    ext.proc.exists 99999999; _rc=$?
    assert_eq 1 "$_rc"
}

test_status_2_and_no_process_for_bad_arguments() {
    _stub_tool ps 'exit 0'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.proc.exists; _a=$?
    ext.proc.exists ''; _b=$?
    ext.proc.exists 1x; _c=$?
    ext.proc.exists 1 2; _d=$?
    PATH=$_p
    assert_eq 2222 "$_a$_b$_c$_d"
    ! _ran ps || fail "ps was started for a bad argument"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 15000 30 'ext.proc.exists "$$"'
}
