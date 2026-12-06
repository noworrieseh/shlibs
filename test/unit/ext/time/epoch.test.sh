# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.time.epoch

# Stubs print 11 (date), 22 (perl) or 33 (python3) so the order and fall-through show.  PATH is limited
# to the stub directory only while ext.time.epoch runs; it is restored before any assertion.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}
_stub_all() {
    _stub_tool date "echo ran > '$TEST_DIR/date.ran'; echo 11"
    _stub_tool perl "echo ran > '$TEST_DIR/perl.ran'; echo 22"
    _stub_tool python3 "echo ran > '$TEST_DIR/python3.ran'; echo 33"
}

test_the_real_tools_agree_on_a_known_time() {
    ext.time.epoch 2023 11 14 12 0 0 v; _rc=$?
    assert_eq 0 "$_rc"
    _o=$(ext.time.epoch 2023 11 14 12 0 0)
    assert_eq "$v" "$_o"
    # noon local on that day is within a day of 1699963200 (noon UTC)
    assert_match "$v" '^16999[0-9]{5}$'
}

test_date_is_first_and_ends_the_search() {
    _stub_all
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.epoch 2023 11 14 12 0 0 v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq 11 "$v"
    assert_no_file "$TEST_DIR/perl.ran"
    assert_no_file "$TEST_DIR/python3.ran"
}

test_perl_when_date_fails_and_python3_is_not_started() {
    _stub_all
    _stub_tool date 'exit 1'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.epoch 2023 11 14 12 0 0 v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq 22 "$v"
    assert_no_file "$TEST_DIR/python3.ran"
}

test_python3_when_date_and_perl_fail() {
    _stub_tool date 'exit 1'
    _stub_tool perl 'exit 1'
    _stub_tool python3 'echo 33'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.epoch 2023 11 14 12 0 0 v
    PATH=$_p
    assert_eq 33 "$v"
}

test_every_tool_fails_or_none_exists() {
    _stub_tool date 'exit 1'
    _stub_tool perl 'exit 1'
    _stub_tool python3 'exit 1'
    v=stale
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.epoch 2023 11 14 12 0 0 v; _a=$?
    _o=$(ext.time.epoch 2023 11 14 12 0 0)
    PATH=/nonexistent
    v=stale
    ext.time.epoch 2023 11 14 12 0 0 v; _b=$?
    PATH=$_p
    assert_eq 11 "$_a$_b"
    assert_empty "$v"
    assert_empty "$_o"
}

test_bad_arguments_start_no_process() {
    _stub_all
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.epoch 2023 11 14 12 0 x v; _a=$?
    ext.time.epoch 2023 11 14 12 0; _b=$?
    ext.time.epoch 2023 11 14 12 0 0 1bad; _c=$?
    ext.time.epoch -1 11 14 12 0 0 v; _d=$?
    PATH=$_p
    assert_eq 2222 "$_a$_b$_c$_d"
    assert_no_file "$TEST_DIR/date.ran"
    assert_no_file "$TEST_DIR/perl.ran"
    assert_no_file "$TEST_DIR/python3.ran"
}

# ---- performance ------------------------------------------------------------

# one date process (about 3 ms on macOS)
test_perf() {
    assert_perf 25000 20 'ext.time.epoch 2023 11 14 12 0 0 t'
}
