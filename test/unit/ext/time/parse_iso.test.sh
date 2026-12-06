# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.time.parse_iso

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that runs BODY.  Call it before PATH is
# changed: it needs mkdir and chmod.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

test_iso_profile_with_a_zone() {
    ext.time.parse_iso '2023-11-14T22:13:20+0000' a
    ext.time.parse_iso '2023-11-14T22:13:20Z' b
    ext.time.parse_iso '2023-01-02T03:04:05-0500' c
    ext.time.parse_iso '2023-11-14T22:13:20+05:30' d
    assert_eq 1700000000 "$a"
    assert_eq 1700000000 "$b"
    assert_eq 1672646645 "$c"
    assert_eq 1699980200 "$d"
}

test_without_a_zone_or_seconds() {
    ext.time.parse_iso '2023-11-14 22:13:20' a
    ext.time.parse_iso '2023-11-14T22:13' b
    ext.time.parse_iso '2023-11-14T22:13:20.987654Z' c
    ext.time.parse_iso '2023-11-14' d
    assert_eq 1700000000 "$a"
    assert_eq 1699999980 "$b"
    assert_eq 1700000000 "$c"
    assert_eq 1699920000 "$d"
}

# perl and python3 answer this year on macOS; GNU date cannot, and hands over to them.
test_a_year_before_1900() {
    ext.time.parse_iso '0999-01-01T00:00:00Z' v; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq -30641760000 "$v"
}

test_printed_without_a_variable() {
    _o=$(ext.time.parse_iso '2023-11-14T22:13:20Z'); _rc=$?
    assert_eq 0 "$_rc"
    assert_eq 1700000000 "$_o"
}

test_invalid_text_starts_no_process() {
    _stub_tool date "echo ran > '$TEST_DIR/date.ran'; echo 99"
    _stub_tool perl "echo ran > '$TEST_DIR/perl.ran'; echo 22"
    _stub_tool python3 "echo ran > '$TEST_DIR/python3.ran'; echo 33"
    _p=$PATH; PATH=$TEST_DIR/bin
    v=stale
    ext.time.parse_iso '2023-02-30' v; _a=$?
    ext.time.parse_iso '2023-13-01' v; _b=$?
    ext.time.parse_iso '2023-11-14T25:00:00Z' v; _c=$?
    ext.time.parse_iso '2023-11-14T22:13:20+25:00' v; _d=$?
    ext.time.parse_iso '2023-11-14T22:13:20Z junk' v; _e=$?
    ext.time.parse_iso '' v; _f=$?
    PATH=$_p
    assert_eq 111111 "$_a$_b$_c$_d$_e$_f"
    assert_empty "$v"
    assert_no_file "$TEST_DIR/date.ran"
    assert_no_file "$TEST_DIR/perl.ran"
    assert_no_file "$TEST_DIR/python3.ran"
}

test_the_setting_is_a_whole_tool_order() {
    _stub_tool date "echo ran > '$TEST_DIR/date.ran'; echo 99"
    _stub_tool perl "echo ran > '$TEST_DIR/perl.ran'; echo 22"
    local SHLIBS_CFG_ext_time_parse_iso='perl date'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.parse_iso '2023-11-14T22:13:20Z' v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq 22 "$v"
    assert_no_file "$TEST_DIR/date.ran"
    assert_file "$TEST_DIR/perl.ran"
}

test_bad_arguments_start_no_process() {
    _stub_tool date "echo ran > '$TEST_DIR/date.ran'; echo 99"
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.parse_iso '2023-11-14T22:13:20Z' 1bad; _a=$?
    ext.time.parse_iso; _b=$?
    PATH=$_p
    assert_eq 22 "$_a$_b"
    assert_no_file "$TEST_DIR/date.ran"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 25000 20 "ext.time.parse_iso '2023-11-14T22:13:20Z' t"
}
