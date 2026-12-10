# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.sleep.operand

# A sleep program of whole seconds only (all POSIX requires), first in PATH: a program, not a function, because in ksh93
# sleep is a builtin and fraction.ksh asks the program by its path.
_whole_seconds_sleep() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\ncase $1 in *.*) exit 1 ;; esac\n' > "$TEST_DIR/bin/sleep"
    chmod +x "$TEST_DIR/bin/sleep"
}

test_unchanged_where_sleep_takes_fractions() {
    __ext_tool_sleep_frac=1
    ext.tool.sleep.operand 0.25 a; _a=$?
    ext.tool.sleep.operand 2 b; _b=$?
    ext.tool.sleep.operand 1.5 c; _c=$?
    assert_eq '0.25 2 1.5' "$a $b $c"
    assert_eq 000 "$_a$_b$_c"
}

test_a_zero_fraction_is_dropped_without_asking_the_program() {
    __ext_tool_sleep_frac=
    ext.tool.sleep.operand 3.000 a; _a=$?
    ext.tool.sleep.operand 0.0 b; _b=$?
    ext.tool.sleep.operand 10.00 c; _c=$?
    assert_eq '3 0 10' "$a $b $c"
    assert_eq 000 "$_a$_b$_c"
    assert_eq '' "$__ext_tool_sleep_frac" "the program was asked"
}

test_rounded_up_where_sleep_takes_whole_seconds() {
    _whole_seconds_sleep
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    __ext_tool_sleep_frac=
    ext.tool.sleep.operand 0.25 a; _a=$?
    ext.tool.sleep.operand 2.5 b; _b=$?
    ext.tool.sleep.operand 010.001 c; _c=$?
    ext.tool.sleep.operand 3 d; _d=$?
    ext.tool.sleep.operand 1.000 e; _e=$?
    PATH=$_p
    assert_eq '1 3 11 3 1' "$a $b $c $d $e"
    assert_eq 11100 "$_a$_b$_c$_d$_e"
}

test_status_2_for_bad_arguments() {
    ext.tool.sleep.operand '' v; _a=$?
    ext.tool.sleep.operand x v; _b=$?
    ext.tool.sleep.operand 1.2.3 v; _c=$?
    ext.tool.sleep.operand -1 v; _d=$?
    ext.tool.sleep.operand .5 v; _e=$?
    ext.tool.sleep.operand 1 1bad; _f=$?
    ext.tool.sleep.operand 1; _g=$?
    assert_eq 2222222 "$_a$_b$_c$_d$_e$_f$_g"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    ext.tool.sleep.fraction
    assert_perf 100 200 'ext.tool.sleep.operand 0.25 v'
}
