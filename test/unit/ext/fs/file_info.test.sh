# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.fs
# import: ext.fs.settimes

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that leaves a mark when it is started.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf "#!/bin/sh\necho started > \"\$0.ran\"\n%s\n" "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}
_ran() { [ -e "$TEST_DIR/bin/$1.ran" ]; }

# _f: a 5-byte file with mode 640
_f() { printf hello > "$TEST_DIR/f"; chmod 640 "$TEST_DIR/f"; }

# _w N LINE: the Nth word of LINE
_w() { printf '%s\n' "$2" | cut -d' ' -f"$1"; }

test_twenty_words_for_a_file() {
    _f
    ext.fs.file_info "$TEST_DIR/f" v; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq 20 "$(printf '%s\n' "$v" | wc -w | tr -d ' ')"
    assert_eq file "$(_w 1 "$v")"
    assert_eq 0640 "$(_w 2 "$v")"
    assert_eq 5 "$(_w 3 "$v")"
    assert_eq "$(id -u)" "$(_w 8 "$v")"
    assert_match "$(_w 9 "$v")" '^[0-9]+$'
    assert_eq "$(id -un)" "$(_w 10 "$v")"
    assert_eq 1 "$(_w 12 "$v")"
}

test_types() {
    mkdir "$TEST_DIR/d"; mkfifo "$TEST_DIR/p"; _f; ln -s f "$TEST_DIR/l"
    assert_eq dir "$(_w 1 "$(ext.fs.file_info "$TEST_DIR/d")")"
    assert_eq fifo "$(_w 1 "$(ext.fs.file_info "$TEST_DIR/p")")"
    assert_eq link "$(_w 1 "$(ext.fs.file_info "$TEST_DIR/l")")"
    assert_eq char "$(_w 1 "$(ext.fs.file_info /dev/null)")"
}

test_L_follows_a_symlink() {
    _f; ln -s f "$TEST_DIR/l"
    assert_eq file "$(_w 1 "$(ext.fs.file_info -L "$TEST_DIR/l")")"
}

test_setuid_perm_has_four_digits() {
    _f; chmod 4755 "$TEST_DIR/f"
    assert_eq 4755 "$(_w 2 "$(ext.fs.file_info "$TEST_DIR/f")")"
}

test_times_are_epoch_seconds_and_btime_is_a_number() {
    _f; touch -t 200001010000 "$TEST_DIR/f"
    ext.fs.file_info "$TEST_DIR/f" v
    _m=$(_w 5 "$v")
    [ "$_m" -gt 900000000 ] && [ "$_m" -lt 1000000000 ] || fail "mtime $_m"
    assert_match "$(_w 7 "$v")" '^[0-9]+$'
}

test_nanoseconds_and_times_before_1970() {
    : > "$TEST_DIR/n"
    ext.fs.settimes 1600000000.25 1600000100.5 "$TEST_DIR/n" || return 0    # no tool here sets a fraction
    ext.fs.file_info "$TEST_DIR/n" v
    assert_eq 1600000000 "$(_w 4 "$v")"; assert_eq 1600000100 "$(_w 5 "$v")"
    assert_eq 250000000 "$(_w 17 "$v")"; assert_eq 500000000 "$(_w 18 "$v")"
    assert_match "$(_w 19 "$v")" '^[0-9]+$'; assert_match "$(_w 20 "$v")" '^[0-9]+$'
    ext.fs.settimes -86400.5 -1.25 "$TEST_DIR/n" || return 0               # needs python3
    ext.fs.file_info "$TEST_DIR/n" v
    assert_eq -86401 "$(_w 4 "$v")"; assert_eq -2 "$(_w 5 "$v")"
    assert_eq 500000000 "$(_w 17 "$v")"; assert_eq 750000000 "$(_w 18 "$v")"
}

test_printed_when_there_is_no_outvar() {
    _f
    ext.fs.file_info "$TEST_DIR/f" v
    assert_eq "$v" "$(ext.fs.file_info "$TEST_DIR/f")"
}

test_a_missing_file_is_status_1_and_outvar_cleared() {
    v=old
    ext.fs.file_info "$TEST_DIR/none" v; _rc=$?
    assert_eq 1 "$_rc"; assert_eq '' "$v"
}

test_status_2_for_bad_arguments_and_a_bad_setting_with_no_process() {
    _stub_tool stat 'echo 1'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.fs.file_info; _a=$?
    ext.fs.file_info -L; _b=$?
    ext.fs.file_info ''; _c=$?
    ext.fs.file_info f 1bad; _d=$?
    ext.fs.file_info f v extra; _e=$?
    local SHLIBS_CFG_ext_fs_file_info='bad tool'
    ext.fs.file_info f t; _f=$?
    PATH=$_p
    assert_eq 222222 "$_a$_b$_c$_d$_e$_f"
    ! _ran stat || fail "stat was started for a bad argument or setting"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    _f
    assert_perf 12000 30 'ext.fs.file_info "$TEST_DIR/f" t'
}
