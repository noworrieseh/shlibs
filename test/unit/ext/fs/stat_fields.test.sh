# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.fs

# The eight file questions, each with a setting of its own.
_fields='size mtime atime ctime mode uid gid nlink'

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that leaves a mark when it is started.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf "#!/bin/sh\necho started > \"\$0.ran\"\n%s\n" "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}
_ran() { [ -e "$TEST_DIR/bin/$1.ran" ]; }

# _f: a 5-byte file with mode 640
_f() { printf hello > "$TEST_DIR/f"; chmod 640 "$TEST_DIR/f"; }

test_size_mode_uid_gid_nlink() {
    _f
    ext.fs.size "$TEST_DIR/f" v; assert_eq 5 "$v"
    ext.fs.mode "$TEST_DIR/f" v; assert_eq 640 "$v"
    ext.fs.uid "$TEST_DIR/f" v; assert_eq "$(id -u)" "$v"
    ext.fs.gid "$TEST_DIR/f" v; assert_match "$v" '^[0-9]+$'
    ext.fs.nlink "$TEST_DIR/f" v; assert_eq 1 "$v"
}

test_times_are_epoch_seconds() {
    _f
    touch -t 200001010000 "$TEST_DIR/f"
    ext.fs.mtime "$TEST_DIR/f" _m
    [ "$_m" -gt 900000000 ] && [ "$_m" -lt 1000000000 ] || fail "mtime $_m"
    ext.fs.atime "$TEST_DIR/f" _a
    ext.fs.ctime "$TEST_DIR/f" _c
    assert_match "$_a$_c" '^[0-9]+$'
}

test_mode_has_no_leading_zeros_and_keeps_the_setuid_digit() {
    _f
    chmod 4755 "$TEST_DIR/f"
    ext.fs.mode "$TEST_DIR/f" v
    assert_eq 4755 "$v"
    chmod 007 "$TEST_DIR/f"
    ext.fs.mode "$TEST_DIR/f" v
    assert_eq 7 "$v"
}

test_a_symlink_is_described_itself() {
    _f
    ln -s f "$TEST_DIR/l"
    ext.fs.size "$TEST_DIR/l" v
    [ "$v" != 5 ] || fail "followed the link"
}

test_printed_when_there_is_no_outvar() {
    _f
    assert_eq 5 "$(ext.fs.size "$TEST_DIR/f")"
}

test_a_missing_file_is_status_1_and_outvar_cleared() {
    v=old
    ext.fs.size "$TEST_DIR/none" v; _rc=$?
    assert_eq 1 "$_rc"; assert_eq '' "$v"
}

test_status_2_for_bad_arguments_and_no_process() {
    _stub_tool stat 'echo 1'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.fs.size; _a=$?
    ext.fs.mode "$TEST_DIR/f" 1bad; _b=$?
    ext.fs.size '' t; _c=$?
    ext.fs.size f 1bad; _d=$?
    ext.fs.size f v extra; _e=$?
    PATH=$_p
    assert_eq 22222 "$_a$_b$_c$_d$_e"
    ! _ran stat || fail "stat was started for a bad argument"
}

test_a_bad_setting_for_every_field_is_status_2_and_starts_nothing() {
    _stub_tool stat 'echo 1'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    local SHLIBS_CFG_ext_fs_size='bad tool' SHLIBS_CFG_ext_fs_mtime='bad tool'
    local SHLIBS_CFG_ext_fs_atime='bad tool' SHLIBS_CFG_ext_fs_ctime='bad tool'
    local SHLIBS_CFG_ext_fs_mode='bad tool' SHLIBS_CFG_ext_fs_uid='bad tool'
    local SHLIBS_CFG_ext_fs_gid='bad tool' SHLIBS_CFG_ext_fs_nlink='bad tool'
    _rcs=
    _rest=$_fields
    while [ -n "$_rest" ]; do
        _f=${_rest%% *}
        case $_rest in *' '*) _rest=${_rest#* } ;; *) _rest= ;; esac
        eval "ext.fs.$_f \"\$TEST_DIR/f\" t"
        _rcs=$_rcs$?
    done
    PATH=$_p
    assert_eq 22222222 "$_rcs"
    ! _ran stat || fail "stat was started for a bad setting"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    _f
    assert_perf 12000 30 'ext.fs.size "$TEST_DIR/f" t'
}
