# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.sleep.sleep

test_waits_and_is_status_0() {
    ext.tool.sleep.sleep 0; assert_eq 0 $?
}

test_a_failing_sleep_is_status_3_and_a_missing_one_status_1() {
    mkdir -p "$TEST_DIR/empty" "$TEST_DIR/bin"; printf '#!/bin/sh\nexit 1\n' > "$TEST_DIR/bin/sleep"; chmod +x "$TEST_DIR/bin/sleep"
    _p=$PATH
    PATH=$TEST_DIR/bin; ext.tool.sleep.sleep 1; _a=$?
    PATH=$TEST_DIR/empty; ext.tool.sleep.sleep 1; _b=$?
    PATH=$_p
    assert_eq 31 "$_a$_b"
}

# a sleep of whole seconds only: a fraction is status 1 (ext.try asks the next tool) and runs nothing past the one
# question; a zero fraction is passed as whole seconds
test_a_fraction_its_sleep_does_not_take_is_status_1() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\necho "$1" >>"$0.args"\ncase $1 in *.*) exit 1 ;; esac\n' > "$TEST_DIR/bin/sleep"
    chmod +x "$TEST_DIR/bin/sleep"
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    __ext_tool_sleep_frac=
    ext.tool.sleep.sleep 0.25; _a=$?
    ext.tool.sleep.sleep 2.000; _b=$?
    PATH=$_p
    assert_eq 10 "$_a$_b"
    assert_eq '0.001 2' "$(tr '\n' ' ' <"$TEST_DIR/bin/sleep.args" | sed 's/ $//')" "the question, then the whole seconds"
}

test_status_2_for_a_wrong_argument_count() {
    ext.tool.sleep.sleep; assert_eq 2 $?
}

test_perf() {
    assert_perf 12000 30 'ext.tool.sleep.sleep 0'
}
