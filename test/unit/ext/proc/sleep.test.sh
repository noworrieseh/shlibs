# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.proc.sleep

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that leaves a mark when it is started.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf "#!/bin/sh\necho started > \"\$0.ran\"\n%s\n" "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}
_ran() { [ -e "$TEST_DIR/bin/$1.ran" ]; }

test_waits_and_takes_a_fraction() {
    ext.proc.sleep 0; _a=$?
    ext.proc.sleep 0.01; _b=$?
    assert_eq 00 "$_a$_b"
}

# a program in PATH, not a function: in ksh93 sleep is a builtin, and sleep.ksh runs the program by its path
test_a_sleep_that_fails_is_status_1() {
    _stub_tool sleep 'exit 1'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.proc.sleep 1; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
}

# _whole_seconds_sleep: a sleep program of whole seconds only (all POSIX requires) that records its operands
_whole_seconds_sleep() {
    _stub_tool sleep 'echo "$1" >>"$0.args"; case $1 in *.*) exit 1 ;; esac'
}

test_a_fraction_the_sleep_program_does_not_take_goes_to_perl() {
    _whole_seconds_sleep
    _stub_tool perl 'exit 0'
    _p=$PATH; PATH=$TEST_DIR/bin
    __ext_tool_sleep_frac=
    ext.proc.sleep 0.25; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    _ran perl || fail 'perl was not asked'
    assert_eq 0.001 "$(cat "$TEST_DIR/bin/sleep.args")" "sleep was asked only whether it takes a fraction"
}

test_rounded_up_when_no_tool_takes_the_fraction() {
    _whole_seconds_sleep
    _p=$PATH; PATH=$TEST_DIR/bin
    __ext_tool_sleep_frac=
    ext.proc.sleep 0.25; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq '0.001 1' "$(tr '\n' ' ' <"$TEST_DIR/bin/sleep.args" | sed 's/ $//')" "the question, then 1 second"
}

test_status_2_and_no_process_for_bad_arguments() {
    _stub_tool sleep 'exit 0'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.proc.sleep; _a=$?
    ext.proc.sleep ''; _b=$?
    ext.proc.sleep -1; _c=$?
    ext.proc.sleep 1.2.3; _d=$?
    ext.proc.sleep abc; _e=$?
    ext.proc.sleep 1 2; _f=$?
    PATH=$_p
    assert_eq 222222 "$_a$_b$_c$_d$_e$_f"
    ! _ran sleep || fail "sleep was started for a bad argument"
}

test_the_setting_chooses_the_tool_order() {
    _stub_tool sleep 'exit 1'
    _stub_tool perl 'exit 0'
    rm -f "$TEST_DIR/bin/sleep.ran" "$TEST_DIR/bin/perl.ran"
    local SHLIBS_CFG_ext_proc_sleep='perl sleep'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.proc.sleep 0; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    _ran perl || fail 'perl was not tried'
    ! _ran sleep || fail 'sleep was tried before perl'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 12000 30 'ext.proc.sleep 0'
}
