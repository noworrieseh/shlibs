# import: ext.fs.stat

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
    ext.fs.stat size "$TEST_DIR/f" v; assert_eq 5 "$v"
    ext.fs.stat mode "$TEST_DIR/f" v; assert_eq 640 "$v"
    ext.fs.stat uid "$TEST_DIR/f" v; assert_eq "$(id -u)" "$v"
    ext.fs.stat gid "$TEST_DIR/f" v; assert_match "$v" '^[0-9]+$'    # a new file takes the group of its directory
    ext.fs.stat nlink "$TEST_DIR/f" v; assert_eq 1 "$v"
}

test_times_are_epoch_seconds() {
    _f
    touch -t 200001010000 "$TEST_DIR/f"
    ext.fs.stat mtime "$TEST_DIR/f" _m
    [ "$_m" -gt 900000000 ] && [ "$_m" -lt 1000000000 ] || fail "mtime $_m"
    ext.fs.stat atime "$TEST_DIR/f" _a
    ext.fs.stat ctime "$TEST_DIR/f" _c
    assert_match "$_a$_c" '^[0-9]+$'
}

test_mode_has_no_leading_zeros_and_keeps_the_setuid_digit() {
    _f
    chmod 4755 "$TEST_DIR/f"
    ext.fs.stat mode "$TEST_DIR/f" v
    assert_eq 4755 "$v"
    chmod 007 "$TEST_DIR/f"
    ext.fs.stat mode "$TEST_DIR/f" v
    assert_eq 7 "$v"
}

test_a_symlink_is_described_itself() {
    _f
    ln -s f "$TEST_DIR/l"
    ext.fs.stat size "$TEST_DIR/l" v
    [ "$v" != 5 ] || fail "followed the link"
}

test_printed_when_there_is_no_outvar() {
    _f
    assert_eq 5 "$(ext.fs.stat size "$TEST_DIR/f")"
}

test_a_missing_file_is_status_1_and_outvar_cleared() {
    v=old
    ext.fs.stat size "$TEST_DIR/none" v; _rc=$?
    assert_eq 1 "$_rc"
    assert_eq '' "$v"
}

test_status_2_and_no_process_for_bad_arguments() {
    _stub_tool stat 'echo 1'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.fs.stat; _a=$?
    ext.fs.stat size; _b=$?
    ext.fs.stat colour f; _c=$?
    ext.fs.stat size ''; _d=$?
    ext.fs.stat size f 1bad; _e=$?
    ext.fs.stat size f v extra; _f=$?
    PATH=$_p
    assert_eq 222222 "$_a$_b$_c$_d$_e$_f"
    # the flavor probe may start stat once for the first valid call, never for these
    ! _ran stat || fail "stat was started for a bad argument"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    _f
    assert_perf 12000 30 'ext.fs.stat size "$TEST_DIR/f" t'
}
