# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.time.parse

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that runs BODY.  Call it before PATH is
# changed: it needs mkdir and chmod.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

# _tz VALUE: set TZ for the next calls (restore with _tz_restore).  A POSIX rule, so no zoneinfo files
# are needed: EST5EDT with the US rules.
_tz() { _tz_old=${TZ-}; _tz_had=${TZ+x}; TZ=$1; export TZ; }
_tz_restore() { if [ -n "$_tz_had" ]; then TZ=$_tz_old; else unset TZ; fi; }
_US='EST5EDT,M3.2.0,M11.1.0'

test_parses_with_the_real_tool() {
    ext.time.parse -u '2023-11-14 22:13:20' '%Y-%m-%d %H:%M:%S' v; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq 1700000000 "$v"
    _o=$(ext.time.parse -u '2023-11-14 22:13:20' '%Y-%m-%d %H:%M:%S')
    assert_eq 1700000000 "$_o"
}

test_fields_are_local_without_the_flag() {
    _tz "$_US"
    ext.time.parse '2023-11-14 22:13:20' '%Y-%m-%d %H:%M:%S' v; _rc=$?
    _tz_restore
    assert_eq 0 "$_rc"
    assert_eq 1700018000 "$v"
}

test_date_only_and_a_literal_percent() {
    ext.time.parse -u '2023-11-14' '%Y-%m-%d' a
    ext.time.parse -u '2023-11-14%' '%Y-%m-%d%%' b
    assert_eq 1699920000 "$a"
    assert_eq 1699920000 "$b"
}

# Validation is done in the shell: text that does not match, impossible dates and bad FORMATs start no
# process.  A bad FORMAT is a usage error (2); text that does not match is answer 1.
test_bad_text_and_format_start_no_process() {
    _stub_tool date "echo ran > '$TEST_DIR/date.ran'; echo 99"
    _stub_tool perl "echo ran > '$TEST_DIR/perl.ran'; echo 22"
    _stub_tool python3 "echo ran > '$TEST_DIR/python3.ran'; echo 33"
    _p=$PATH; PATH=$TEST_DIR/bin
    v=stale
    ext.time.parse x '%Y-%m-%d' v; _a=$?
    ext.time.parse '2023-02-30' '%Y-%m-%d' v; _b=$?
    ext.time.parse '2023-11-14 junk' '%Y-%m-%d' v; _c=$?
    ext.time.parse '2023-11-14' '%Q-%m-%d' v; _d=$?
    ext.time.parse '2023-11-14' '%Y-%m-%d %z' v; _e=$?
    ext.time.parse '2023-11-14' '%Y-%Y-%m-%d' v; _f=$?
    ext.time.parse '2023-11-14' '%Y-%m-%d %H' v; _g=$?
    PATH=$_p
    assert_eq 1112222 "$_a$_b$_c$_d$_e$_f$_g"
    assert_empty "$v"
    assert_no_file "$TEST_DIR/date.ran"
    assert_no_file "$TEST_DIR/perl.ran"
    assert_no_file "$TEST_DIR/python3.ran"
}

test_the_setting_is_a_whole_tool_order_and_date_answers_first() {
    _stub_tool date "echo ran > '$TEST_DIR/date.ran'; echo 99"
    _stub_tool perl "echo ran > '$TEST_DIR/perl.ran'; echo 22"
    _stub_tool python3 "echo ran > '$TEST_DIR/python3.ran'; echo 33"
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.parse '2023-11-14' '%Y-%m-%d' v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq 99 "$v"
    assert_file "$TEST_DIR/date.ran"
    assert_no_file "$TEST_DIR/perl.ran"
    assert_no_file "$TEST_DIR/python3.ran"
}

test_the_setting_can_put_a_later_tool_first() {
    _stub_tool date "echo ran > '$TEST_DIR/date.ran'; echo 99"
    _stub_tool perl "echo ran > '$TEST_DIR/perl.ran'; echo 22"
    _stub_tool python3 "echo ran > '$TEST_DIR/python3.ran'; echo 33"
    local SHLIBS_CFG_ext_time_parse='python3 date'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.parse '2023-11-14' '%Y-%m-%d' v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq 33 "$v"
    assert_no_file "$TEST_DIR/date.ran"
    assert_file "$TEST_DIR/python3.ran"
}

test_a_tool_that_cannot_answer_hands_over() {
    _stub_tool date 'exit 1'
    _stub_tool perl "echo ran > '$TEST_DIR/perl.ran'; echo 22"
    _stub_tool python3 "echo ran > '$TEST_DIR/python3.ran'; echo 33"
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.parse '2023-11-14' '%Y-%m-%d' v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq 22 "$v"
    assert_file "$TEST_DIR/perl.ran"
    assert_no_file "$TEST_DIR/python3.ran"
}

test_when_no_tool_answers() {
    _stub_tool date 'exit 1'
    _stub_tool perl 'exit 1'
    _stub_tool python3 'exit 1'
    v=stale
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.parse '2023-11-14' '%Y-%m-%d' v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_empty "$v"
}

test_bad_arguments_start_no_process() {
    _stub_tool date "echo ran > '$TEST_DIR/date.ran'; echo 99"
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.time.parse '2023-11-14' '%Y-%m-%d' 1bad; _a=$?
    ext.time.parse '2023-11-14'; _b=$?
    ext.time.parse -u '2023-11-14'; _c=$?
    PATH=$_p
    assert_eq 222 "$_a$_b$_c"
    assert_no_file "$TEST_DIR/date.ran"
}

# ---- performance ------------------------------------------------------------

# One date process (about 2 ms on macOS, 0.4 ms on Linux) plus shell validation.
test_perf() {
    assert_perf 25000 20 "ext.time.parse -u '2023-11-14' %Y-%m-%d t"
}
