# import: ext.fs.statall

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

test_sixteen_words_for_a_file() {
    _f
    ext.fs.statall "$TEST_DIR/f" v; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq 16 "$(printf '%s\n' "$v" | wc -w | tr -d ' ')"
    assert_eq file "$(_w 1 "$v")"
    assert_eq 0640 "$(_w 2 "$v")"
    assert_eq 5 "$(_w 3 "$v")"
    assert_eq "$(id -u)" "$(_w 8 "$v")"
    assert_match "$(_w 9 "$v")" '^[0-9]+$'    # a new file takes the group of its directory
    assert_eq "$(id -un)" "$(_w 10 "$v")"
    assert_eq 1 "$(_w 12 "$v")"
}

test_types() {
    mkdir "$TEST_DIR/d"; mkfifo "$TEST_DIR/p"; _f; ln -s f "$TEST_DIR/l"
    assert_eq dir "$(_w 1 "$(ext.fs.statall "$TEST_DIR/d")")"
    assert_eq fifo "$(_w 1 "$(ext.fs.statall "$TEST_DIR/p")")"
    assert_eq link "$(_w 1 "$(ext.fs.statall "$TEST_DIR/l")")"
    assert_eq char "$(_w 1 "$(ext.fs.statall /dev/null)")"
}

test_L_follows_a_symlink() {
    _f; ln -s f "$TEST_DIR/l"
    assert_eq file "$(_w 1 "$(ext.fs.statall -L "$TEST_DIR/l")")"
}

test_setuid_perm_has_four_digits() {
    _f; chmod 4755 "$TEST_DIR/f"
    assert_eq 4755 "$(_w 2 "$(ext.fs.statall "$TEST_DIR/f")")"
}

test_times_are_epoch_seconds_and_btime_is_a_number() {
    _f; touch -t 200001010000 "$TEST_DIR/f"
    ext.fs.statall "$TEST_DIR/f" v
    _m=$(_w 5 "$v")
    [ "$_m" -gt 900000000 ] && [ "$_m" -lt 1000000000 ] || fail "mtime $_m"
    assert_match "$(_w 7 "$v")" '^[0-9]+$'
}

test_printed_when_there_is_no_outvar() {
    _f
    ext.fs.statall "$TEST_DIR/f" v
    assert_eq "$v" "$(ext.fs.statall "$TEST_DIR/f")"
}

test_a_missing_file_is_status_1_and_outvar_cleared() {
    v=old
    ext.fs.statall "$TEST_DIR/none" v; _rc=$?
    assert_eq 1 "$_rc"
    assert_eq '' "$v"
}

test_status_2_and_no_process_for_bad_arguments() {
    _stub_tool stat 'echo 1'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.fs.statall; _a=$?
    ext.fs.statall -L; _b=$?
    ext.fs.statall ''; _c=$?
    ext.fs.statall f 1bad; _d=$?
    ext.fs.statall f v extra; _e=$?
    PATH=$_p
    assert_eq 22222 "$_a$_b$_c$_d$_e"
    ! _ran stat || fail "stat was started for a bad argument"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    _f
    assert_perf 12000 30 'ext.fs.statall "$TEST_DIR/f" t'
}
