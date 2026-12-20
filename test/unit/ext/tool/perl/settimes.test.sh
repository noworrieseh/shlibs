# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.perl.settimes

_have() { command -v perl >/dev/null 2>&1; }
_none() { mkdir -p "$TEST_DIR/empty"; _p=$PATH; PATH=$TEST_DIR/empty; }
# _t FILE a|m   the access or modification time as perl reads it (seconds, with the fraction)
_t() { perl -MTime::HiRes=stat -e '$i = $ARGV[1] eq "a" ? 8 : 9; printf "%.6f", (stat $ARGV[0])[$i]' "$1" "$2"; }

test_sets_both_times() {
    _have || return 0
    : > "$TEST_DIR/a"
    ext.tool.perl.settimes 1600000000 1600000100 "$TEST_DIR/a"; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq 1600000000.000000 "$(_t "$TEST_DIR/a" a)"; assert_eq 1600000100.000000 "$(_t "$TEST_DIR/a" m)"
}

test_a_fraction_is_kept_to_the_microsecond() {
    _have || return 0
    : > "$TEST_DIR/a"
    ext.tool.perl.settimes 1600000000.25 1600000100.500001 "$TEST_DIR/a"; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq 1600000000.250000 "$(_t "$TEST_DIR/a" a)"; assert_eq 1600000100.500001 "$(_t "$TEST_DIR/a" m)"
}

test_one_time_set_and_the_other_left_alone() {
    _have || return 0
    : > "$TEST_DIR/a"
    ext.tool.perl.settimes 1600000000.5 1600000100 "$TEST_DIR/a"
    ext.tool.perl.settimes - 1500000000 "$TEST_DIR/a"
    assert_eq 1600000000.500000 "$(_t "$TEST_DIR/a" a)"; assert_eq 1500000000.000000 "$(_t "$TEST_DIR/a" m)"
    ext.tool.perl.settimes 1400000000 - "$TEST_DIR/a"
    assert_eq 1400000000.000000 "$(_t "$TEST_DIR/a" a)"; assert_eq 1500000000.000000 "$(_t "$TEST_DIR/a" m)"
}

test_now_is_one_instant_for_both_times() {
    _have || return 0
    : > "$TEST_DIR/a"
    ext.tool.perl.settimes 1 2 "$TEST_DIR/a"
    ext.tool.perl.settimes now now "$TEST_DIR/a"; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq "$(_t "$TEST_DIR/a" a)" "$(_t "$TEST_DIR/a" m)"
    _d=$(( $(date +%s) - $(_t "$TEST_DIR/a" m | cut -d. -f1) ))
    [ "$_d" -ge -5 ] && [ "$_d" -le 60 ] || fail "$_d s from now"
}

test_a_time_before_1970_is_declined_with_status_1() {
    _have || return 0
    : > "$TEST_DIR/a"
    ext.tool.perl.settimes -86400 5 "$TEST_DIR/a"; _a=$?
    ext.tool.perl.settimes 5 -1.5 "$TEST_DIR/a"; _b=$?
    assert_eq 1 "$_a"; assert_eq 1 "$_b"
}

test_h_is_declined_with_status_1() {
    _have || return 0
    : > "$TEST_DIR/a"; ln -s a "$TEST_DIR/l"
    ext.tool.perl.settimes -h 1 2 "$TEST_DIR/l"; _rc=$?
    assert_eq 1 "$_rc"
}

test_a_missing_file_is_status_3_and_is_not_created_and_the_others_are_set() {
    _have || return 0
    : > "$TEST_DIR/a"
    ext.tool.perl.settimes 1600000000 1600000000 "$TEST_DIR/none" "$TEST_DIR/a"; _rc=$?
    assert_eq 3 "$_rc"
    [ ! -e "$TEST_DIR/none" ] || fail "a missing file was created"
    assert_eq 1600000000.000000 "$(_t "$TEST_DIR/a" m)"
}

test_a_file_named_like_an_option() {
    _have || return 0
    mkdir -p "$TEST_DIR/w"; : > "$TEST_DIR/w/-x"
    (cd "$TEST_DIR/w" && ext.tool.perl.settimes 1600000000 1600000100 -x); _rc=$?
    assert_eq 0 "$_rc"
}

test_status_1_without_the_tool() {
    _none; ext.tool.perl.settimes 1 2 a; _rc=$?; PATH=$_p
    assert_eq 1 "$_rc"
}

test_status_2_for_too_few_arguments() {
    ext.tool.perl.settimes; _a=$?; ext.tool.perl.settimes 1 2; _b=$?
    assert_eq 2 "$_a"; assert_eq 2 "$_b"
}

test_perf() {
    _have || return 0
    : > "$TEST_DIR/p"
    assert_perf 30000 30 'ext.tool.perl.settimes 1600000000 1600000100 "$TEST_DIR/p"'
}
