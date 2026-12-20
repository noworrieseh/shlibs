# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.touch.settimes

_none() { mkdir -p "$TEST_DIR/empty"; _p=$PATH; PATH=$TEST_DIR/empty; }
# _t FILE a|m   the access or modification time in whole seconds
_t() {
    case $2 in a) _i=8 ;; *) _i=9 ;; esac
    perl -e 'my ($f, $i) = @ARGV; print((lstat $f)[$i])' "$1" "$_i" 2>/dev/null || python3 -c 'import os,sys;s=os.lstat(sys.argv[1]);print(int(s.st_atime if sys.argv[2]=="a" else s.st_mtime))' "$1" "$2"
}
_have() { command -v touch >/dev/null 2>&1; }

test_sets_both_times() {
    : > "$TEST_DIR/a"
    ext.tool.touch.settimes 1600000000 1600000100 "$TEST_DIR/a"; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq 1600000000 "$(_t "$TEST_DIR/a" a)"; assert_eq 1600000100 "$(_t "$TEST_DIR/a" m)"
}

test_one_time_set_and_the_other_left_alone() {
    : > "$TEST_DIR/a"
    ext.tool.touch.settimes 1600000000 1600000100 "$TEST_DIR/a"
    ext.tool.touch.settimes - 1500000000 "$TEST_DIR/a"
    assert_eq 1600000000 "$(_t "$TEST_DIR/a" a)"; assert_eq 1500000000 "$(_t "$TEST_DIR/a" m)"
    ext.tool.touch.settimes 1400000000 - "$TEST_DIR/a"
    assert_eq 1400000000 "$(_t "$TEST_DIR/a" a)"; assert_eq 1500000000 "$(_t "$TEST_DIR/a" m)"
}

test_now_is_the_current_time() {
    : > "$TEST_DIR/a"
    ext.tool.touch.settimes 1600000000 1600000000 "$TEST_DIR/a"
    ext.tool.touch.settimes now - "$TEST_DIR/a"
    _n=$(_t "$TEST_DIR/a" a); _d=$(( $(date +%s) - _n ))
    [ "$_d" -ge -5 ] && [ "$_d" -le 60 ] || fail "atime $_n is $_d s from now"
    assert_eq 1600000000 "$(_t "$TEST_DIR/a" m)"
    ext.tool.touch.settimes now now "$TEST_DIR/a"
    _d=$(( $(date +%s) - $(_t "$TEST_DIR/a" m) ))
    [ "$_d" -ge -5 ] && [ "$_d" -le 60 ] || fail "mtime is $_d s from now"
}

test_a_time_before_1970() {
    : > "$TEST_DIR/a"
    ext.tool.touch.settimes -86400 -1 "$TEST_DIR/a"; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq -86400 "$(_t "$TEST_DIR/a" a)"; assert_eq -1 "$(_t "$TEST_DIR/a" m)"
}

test_a_zero_fraction_is_whole_seconds() {
    : > "$TEST_DIR/a"
    ext.tool.touch.settimes 1600000000.000 1600000100.0 "$TEST_DIR/a"; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq 1600000100 "$(_t "$TEST_DIR/a" m)"
}

test_a_fraction_is_declined_with_status_1() {
    : > "$TEST_DIR/a"
    ext.tool.touch.settimes 1600000000.5 1600000100 "$TEST_DIR/a"; _a=$?
    ext.tool.touch.settimes 1600000000 1600000100.000000001 "$TEST_DIR/a"; _b=$?
    assert_eq 1 "$_a"; assert_eq 1 "$_b"
}

test_a_year_touch_cannot_write_is_declined_with_status_1() {
    : > "$TEST_DIR/a"
    ext.tool.touch.settimes 300000000000 1 "$TEST_DIR/a"; _rc=$?
    assert_eq 1 "$_rc"
}

test_h_sets_the_link_and_not_its_target() {
    : > "$TEST_DIR/a"; ln -s a "$TEST_DIR/l"
    ext.tool.touch.settimes 1600000000 1600000000 "$TEST_DIR/a"
    ext.tool.touch.settimes -h 1700000000 1700000100 "$TEST_DIR/l"; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq 1700000100 "$(_t "$TEST_DIR/l" m)"; assert_eq 1600000000 "$(_t "$TEST_DIR/a" m)"
}

test_a_missing_file_is_status_3_and_is_not_created_and_the_others_are_set() {
    : > "$TEST_DIR/a"
    ext.tool.touch.settimes 1600000000 1600000000 "$TEST_DIR/none" "$TEST_DIR/a"; _rc=$?
    assert_eq 3 "$_rc"
    [ ! -e "$TEST_DIR/none" ] || fail "a missing file was created"
    assert_eq 1600000000 "$(_t "$TEST_DIR/a" m)"
}

test_a_dangling_link_is_status_3_unless_h() {
    ln -s nothere "$TEST_DIR/d"
    ext.tool.touch.settimes 1 2 "$TEST_DIR/d"; _a=$?
    ext.tool.touch.settimes -h 1 2 "$TEST_DIR/d"; _b=$?
    assert_eq 3 "$_a"; assert_eq 0 "$_b"
}

test_a_file_named_like_an_option() {
    mkdir -p "$TEST_DIR/w"; : > "$TEST_DIR/w/-x"
    (cd "$TEST_DIR/w" && ext.tool.touch.settimes 1600000000 1600000100 -x); _rc=$?
    assert_eq 0 "$_rc"
}

test_status_1_without_the_tool() {
    _none; ext.tool.touch.settimes 1 2 a; _rc=$?; PATH=$_p
    assert_eq 1 "$_rc"
}

test_status_2_for_too_few_arguments() {
    ext.tool.touch.settimes; _a=$?; ext.tool.touch.settimes 1 2; _b=$?; ext.tool.touch.settimes -h 1 2; _c=$?
    assert_eq 2 "$_a"; assert_eq 2 "$_b"; assert_eq 2 "$_c"
}

test_perf() {
    : > "$TEST_DIR/p"
    assert_perf 30000 20 'ext.tool.touch.settimes 1600000000 1600000100 "$TEST_DIR/p"'
}
