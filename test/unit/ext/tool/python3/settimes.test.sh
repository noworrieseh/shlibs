# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.python3.settimes

_have() { command -v python3 >/dev/null 2>&1; }
_none() { mkdir -p "$TEST_DIR/empty"; _p=$PATH; PATH=$TEST_DIR/empty; }
# _ns FILE a|m   the access or modification time in nanoseconds (the file itself, not a link's target)
_ns() { python3 -c 'import os,sys;s=os.lstat(sys.argv[1]);print(s.st_atime_ns if sys.argv[2]=="a" else s.st_mtime_ns)' "$1" "$2"; }

test_sets_both_times_in_nanoseconds() {
    _have || return 0
    : > "$TEST_DIR/a"
    ext.tool.python3.settimes 1234567890.123456789 1234567891.5 "$TEST_DIR/a"; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq 1234567890123456789 "$(_ns "$TEST_DIR/a" a)"; assert_eq 1234567891500000000 "$(_ns "$TEST_DIR/a" m)"
}

test_a_short_fraction_is_padded_not_scaled() {
    _have || return 0
    : > "$TEST_DIR/a"
    ext.tool.python3.settimes 1600000000.001 1600000000.1 "$TEST_DIR/a"
    assert_eq 1600000000001000000 "$(_ns "$TEST_DIR/a" a)"; assert_eq 1600000000100000000 "$(_ns "$TEST_DIR/a" m)"
}

test_one_time_set_and_the_other_left_alone() {
    _have || return 0
    : > "$TEST_DIR/a"
    ext.tool.python3.settimes 1600000000.25 1600000100.75 "$TEST_DIR/a"
    ext.tool.python3.settimes - 1500000000 "$TEST_DIR/a"
    assert_eq 1600000000250000000 "$(_ns "$TEST_DIR/a" a)"; assert_eq 1500000000000000000 "$(_ns "$TEST_DIR/a" m)"
    ext.tool.python3.settimes 1400000000 - "$TEST_DIR/a"
    assert_eq 1400000000000000000 "$(_ns "$TEST_DIR/a" a)"; assert_eq 1500000000000000000 "$(_ns "$TEST_DIR/a" m)"
}

test_now_is_one_instant_for_both_times() {
    _have || return 0
    : > "$TEST_DIR/a"
    ext.tool.python3.settimes 1 2 "$TEST_DIR/a"
    ext.tool.python3.settimes now now "$TEST_DIR/a"; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq "$(_ns "$TEST_DIR/a" a)" "$(_ns "$TEST_DIR/a" m)"
    _d=$(( $(date +%s) - $(_ns "$TEST_DIR/a" m) / 1000000000 ))
    [ "$_d" -ge -5 ] && [ "$_d" -le 60 ] || fail "$_d s from now"
}

test_times_before_1970() {
    _have || return 0
    : > "$TEST_DIR/a"
    ext.tool.python3.settimes -86400.5 -1 "$TEST_DIR/a"; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq -86400500000000 "$(_ns "$TEST_DIR/a" a)"; assert_eq -1000000000 "$(_ns "$TEST_DIR/a" m)"
}

test_h_sets_the_link_and_not_its_target() {
    _have || return 0
    : > "$TEST_DIR/a"; ln -s a "$TEST_DIR/l"
    ext.tool.python3.settimes 1600000000 1600000000 "$TEST_DIR/a"
    ext.tool.python3.settimes -h 1700000000 1700000100 "$TEST_DIR/l"; _rc=$?
    [ "$_rc" -eq 1 ] && return 0    # a system that cannot set the time of a link
    assert_eq 0 "$_rc"
    assert_eq 1700000100000000000 "$(_ns "$TEST_DIR/l" m)"; assert_eq 1600000000000000000 "$(_ns "$TEST_DIR/a" m)"
}

test_a_missing_file_is_status_3_and_is_not_created_and_the_others_are_set() {
    _have || return 0
    : > "$TEST_DIR/a"
    ext.tool.python3.settimes 1600000000 1600000000 "$TEST_DIR/none" "$TEST_DIR/a"; _rc=$?
    assert_eq 3 "$_rc"
    [ ! -e "$TEST_DIR/none" ] || fail "a missing file was created"
    assert_eq 1600000000000000000 "$(_ns "$TEST_DIR/a" m)"
}

test_a_dangling_link_is_status_3_unless_h() {
    _have || return 0
    ln -s nothere "$TEST_DIR/d"
    ext.tool.python3.settimes 1 2 "$TEST_DIR/d"; _a=$?
    ext.tool.python3.settimes -h 1 2 "$TEST_DIR/d"; _b=$?
    assert_eq 3 "$_a"
    [ "$_b" -eq 0 ] || [ "$_b" -eq 1 ] || fail "-h on a dangling link: $_b"
}

test_a_file_named_like_an_option() {
    _have || return 0
    mkdir -p "$TEST_DIR/w"; : > "$TEST_DIR/w/-x"
    (cd "$TEST_DIR/w" && ext.tool.python3.settimes 1600000000 1600000100 -x); _rc=$?
    assert_eq 0 "$_rc"
}

test_status_1_without_the_tool() {
    _none; ext.tool.python3.settimes 1 2 a; _rc=$?; PATH=$_p
    assert_eq 1 "$_rc"
}

test_status_2_for_too_few_arguments() {
    ext.tool.python3.settimes; _a=$?; ext.tool.python3.settimes 1 2; _b=$?; ext.tool.python3.settimes -h 1 2; _c=$?
    assert_eq 2 "$_a"; assert_eq 2 "$_b"; assert_eq 2 "$_c"
}

test_perf() {
    _have || return 0
    : > "$TEST_DIR/p"
    assert_perf 90000 20 'ext.tool.python3.settimes 1600000000.5 1600000100 "$TEST_DIR/p"'
}
