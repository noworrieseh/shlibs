# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.python3.touch

_have() { command -v python3 >/dev/null 2>&1; }
_none() { mkdir -p "$TEST_DIR/empty"; _p=$PATH; PATH=$TEST_DIR/empty; }

test_creates_a_missing_file_and_keeps_an_existing_one() {
    _have || return 0
    printf keep > "$TEST_DIR/a"
    ext.tool.python3.touch "$TEST_DIR/a" "$TEST_DIR/b"; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq keep "$(cat "$TEST_DIR/a")"; [ -f "$TEST_DIR/b" ] || fail "not created"
}

test_t_sets_the_time_as_utc() {
    _have || return 0
    ext.tool.python3.touch -t 200203041530.07 "$TEST_DIR/a"; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq 1015255807 "$(perl -e 'print((stat shift)[9])' "$TEST_DIR/a" 2>/dev/null || python3 -c 'import os,sys;print(int(os.stat(sys.argv[1]).st_mtime))' "$TEST_DIR/a")"
}

_mt() { perl -e 'print((stat shift)[9])' "$1" 2>/dev/null || python3 -c 'import os,sys;print(int(os.stat(sys.argv[1]).st_mtime))' "$1"; }

test_t_two_digit_years_and_no_year() {
    _have || return 0
    ext.tool.python3.touch -t 7001010000 "$TEST_DIR/a"; ext.tool.python3.touch -t 0101010000 "$TEST_DIR/b"; ext.tool.python3.touch -t 6901010000 "$TEST_DIR/c"
    assert_eq 0 "$(_mt "$TEST_DIR/a")"; assert_eq 978307200 "$(_mt "$TEST_DIR/b")"; assert_eq -31536000 "$(_mt "$TEST_DIR/c")"
    ext.tool.python3.touch -t 01010000 "$TEST_DIR/d"
    assert_eq "$(date -u +%Y)-01-01" "$(python3 -c 'import os,sys,time;print(time.strftime("%Y-%m-%d", time.gmtime(os.stat(sys.argv[1]).st_mtime)))' "$TEST_DIR/d" 2>/dev/null || perl -e 'my @t=gmtime((stat shift)[9]); printf "%04d-%02d-%02d", $t[5]+1900,$t[4]+1,$t[3]' "$TEST_DIR/d")"
}

test_a_stamp_of_another_shape_is_status_1() {
    _have || return 0
    for _s in 12 abc 200203041 20020304153 1.5 ''; do
        ext.tool.python3.touch -t "$_s" "$TEST_DIR/a"; _rc=$?
        assert_eq 1 "$_rc"
    done
}

test_an_impossible_time_is_status_3() {
    _have || return 0
    ext.tool.python3.touch -t 201313010000 "$TEST_DIR/a"; _rc=$?
    assert_eq 3 "$_rc"
}

test_a_file_in_a_missing_directory_is_status_3() {
    _have || return 0
    ext.tool.python3.touch "$TEST_DIR/none/a"; _rc=$?
    assert_eq 3 "$_rc"
}

test_status_1_without_the_tool() {
    _none; ext.tool.python3.touch a; _rc=$?; PATH=$_p
    assert_eq 1 "$_rc"
}

test_status_2_for_no_file() {
    ext.tool.python3.touch; _a=$?; ext.tool.python3.touch -t 200203041530 ; _b=$?
    assert_eq 2 "$_a"; assert_eq 2 "$_b"
}

test_perf() {
    _have || return 0
    : > "$TEST_DIR/p"
    assert_perf 60000 20 'ext.tool.python3.touch "$TEST_DIR/p"'
}
