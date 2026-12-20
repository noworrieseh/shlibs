# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.fs.settimes
# import: ext.fs

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that leaves a mark when it is started.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf "#!/bin/sh\necho started > \"\$0.ran\"\n%s\n" "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}
_ran() { [ -e "$TEST_DIR/bin/$1.ran" ]; }
_have() { command -v "$1" >/dev/null 2>&1; }
_ns() { python3 -c 'import os,sys;s=os.lstat(sys.argv[1]);print(s.st_atime_ns if sys.argv[2]=="a" else s.st_mtime_ns)' "$1" "$2"; }

test_sets_the_times_of_an_existing_file() {
    : > "$TEST_DIR/a"
    ext.fs.settimes 1600000000 1600000100 "$TEST_DIR/a"; _rc=$?
    assert_eq 0 "$_rc"
    ext.fs.atime "$TEST_DIR/a" _a; ext.fs.mtime "$TEST_DIR/a" _m
    assert_eq 1600000000 "$_a"; assert_eq 1600000100 "$_m"
}

test_a_time_can_be_left_alone_or_be_now() {
    : > "$TEST_DIR/a"
    ext.fs.settimes 1600000000 1600000100 "$TEST_DIR/a"
    ext.fs.settimes - now "$TEST_DIR/a"
    ext.fs.atime "$TEST_DIR/a" _a; ext.fs.mtime "$TEST_DIR/a" _m
    assert_eq 1600000000 "$_a"
    _d=$(( $(date +%s) - _m ))
    [ "$_d" -ge -5 ] && [ "$_d" -le 60 ] || fail "mtime is $_d s from now"
}

test_a_fraction_is_kept_exactly_when_python3_is_there() {
    _have python3 || return 0
    : > "$TEST_DIR/a"
    ext.fs.settimes 1234567890.123456789 1234567891.5 "$TEST_DIR/a"; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq 1234567890123456789 "$(_ns "$TEST_DIR/a" a)"; assert_eq 1234567891500000000 "$(_ns "$TEST_DIR/a" m)"
}

test_a_time_before_1970() {
    : > "$TEST_DIR/a"
    ext.fs.settimes -86400 -2 "$TEST_DIR/a"; _rc=$?
    assert_eq 0 "$_rc"
    ext.fs.mtime "$TEST_DIR/a" _m
    assert_eq -2 "$_m"
}

test_h_sets_the_link_itself() {
    : > "$TEST_DIR/a"; ln -s a "$TEST_DIR/l"
    ext.fs.settimes 1600000000 1600000000 "$TEST_DIR/a"
    ext.fs.settimes -h 1700000000 1700000100 "$TEST_DIR/l"; _rc=$?
    [ "$_rc" -eq 3 ] && return 0    # no tool here can set the time of a link
    assert_eq 0 "$_rc"
    ext.fs.mtime "$TEST_DIR/a" _m
    assert_eq 1600000000 "$_m"
}

test_a_missing_file_is_status_1_and_is_not_created() {
    ext.fs.settimes 1 2 "$TEST_DIR/none"; _rc=$?
    assert_eq 1 "$_rc"
    [ ! -e "$TEST_DIR/none" ] || fail "a missing file was created"
}

test_every_file_is_tried() {
    : > "$TEST_DIR/a"
    ext.fs.settimes 1600000000 1600000100 "$TEST_DIR/none" "$TEST_DIR/a"; _rc=$?
    assert_eq 1 "$_rc"
    ext.fs.mtime "$TEST_DIR/a" _m
    assert_eq 1600000100 "$_m"
}

test_touch_alone_declines_a_fraction_with_status_3() {
    : > "$TEST_DIR/a"
    local SHLIBS_CFG_ext_fs_settimes=touch
    ext.fs.settimes 1600000000.5 1600000100 "$TEST_DIR/a"; _rc=$?
    assert_eq 3 "$_rc"
}

test_perl_alone_declines_h_and_a_negative_time_with_status_3() {
    _have perl || return 0
    : > "$TEST_DIR/a"; ln -s a "$TEST_DIR/l"
    local SHLIBS_CFG_ext_fs_settimes=perl
    ext.fs.settimes -h 1 2 "$TEST_DIR/l"; _a=$?
    ext.fs.settimes -5 2 "$TEST_DIR/a"; _b=$?
    assert_eq 3 "$_a"; assert_eq 3 "$_b"
}

test_the_setting_chooses_the_tool_and_the_next_one_answers_when_one_declines() {
    : > "$TEST_DIR/a"
    _stub_tool touch 'exit 1'
    _stub_tool python3 'exit 0'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    local SHLIBS_CFG_ext_fs_settimes='python3 touch'
    ext.fs.settimes 1 2 "$TEST_DIR/a"; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    _ran python3 || fail "python3 was not asked first"
    ! _ran touch || fail "touch was asked after python3 had answered"
}

test_status_2_and_no_process_for_a_bad_argument() {
    : > "$TEST_DIR/a"
    _stub_tool touch 'exit 0'; _stub_tool perl 'exit 0'; _stub_tool python3 'exit 0'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.fs.settimes; _r1=$?
    ext.fs.settimes 1 2; _r2=$?
    ext.fs.settimes - - "$TEST_DIR/a"; _r3=$?
    ext.fs.settimes 1x 2 "$TEST_DIR/a"; _r4=$?
    ext.fs.settimes 1. 2 "$TEST_DIR/a"; _r5=$?
    ext.fs.settimes .5 2 "$TEST_DIR/a"; _r6=$?
    ext.fs.settimes 1.1234567891 2 "$TEST_DIR/a"; _r7=$?
    ext.fs.settimes 1234567890123 2 "$TEST_DIR/a"; _r8=$?
    ext.fs.settimes --5 2 "$TEST_DIR/a"; _r9=$?
    ext.fs.settimes -x 1 2 "$TEST_DIR/a"; _r10=$?
    ext.fs.settimes -h 1 2; _r11=$?
    PATH=$_p
    assert_eq 22222222 "$_r1$_r2$_r3$_r4$_r5$_r6$_r7$_r8"
    assert_eq 2 "$_r9"; assert_eq 2 "$_r10"; assert_eq 2 "$_r11"
    for _t in touch perl python3; do ! _ran "$_t" || fail "$_t was started for a bad argument"; done
}

_bad_setting() { local SHLIBS_CFG_ext_fs_settimes='bad tool'; ext.fs.settimes 1 2 "$1"; }

test_status_2_for_a_bad_setting_and_3_when_no_tool_can_answer() {
    : > "$TEST_DIR/a"
    _bad_setting "$TEST_DIR/a"; _a=$?
    mkdir -p "$TEST_DIR/empty"; _p=$PATH; PATH=$TEST_DIR/empty
    ext.fs.settimes 1 2 "$TEST_DIR/a"; _b=$?
    PATH=$_p
    assert_eq 2 "$_a"; assert_eq 3 "$_b"
}

test_perf() {
    : > "$TEST_DIR/pf"
    assert_perf 30000 20 'ext.fs.settimes 1600000000 1600000100 "$TEST_DIR/pf"'
}
