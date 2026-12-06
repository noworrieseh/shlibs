# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.nproc.cpus

test_a_positive_number_when_the_tool_is_there() {
    ext.tool.nproc.avail || return 0
    ext.tool.nproc.cpus v; _rc=$?
    assert_eq 0 "$_rc"; assert_match "$v" '^[1-9][0-9]*$'
}

test_a_stub_that_says_a_number_is_taken_and_one_that_says_zero_is_not() {
    mkdir -p "$TEST_DIR/bin"; printf '#!/bin/sh\necho 6\n' > "$TEST_DIR/bin/nproc"; chmod +x "$TEST_DIR/bin/nproc"
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.nproc.cpus v; _a=$?
    printf '#!/bin/sh\necho 0\n' > "$TEST_DIR/bin/nproc"
    ext.tool.nproc.cpus w; _b=$?
    PATH=$_p
    assert_eq 01 "$_a$_b"; assert_eq 6 "$v"; assert_eq '' "$w"
}

test_status_1_when_missing() {
    mkdir -p "$TEST_DIR/empty"
    _p=$PATH; PATH=$TEST_DIR/empty; v=old
    ext.tool.nproc.cpus v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"; assert_eq '' "$v"
}

test_status_2_for_a_wrong_argument_count() {
    ext.tool.nproc.cpus; _a=$?
    assert_eq 2 "$_a"
}

test_perf() {
    assert_perf 12000 30 'ext.tool.nproc.cpus t'
}
