# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.fs.touch
# import: ext.fs

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that leaves a mark when it is started.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf "#!/bin/sh\necho started > \"\$0.ran\"\n%s\n" "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}
_ran() { [ -e "$TEST_DIR/bin/$1.ran" ]; }

test_creates_a_file_and_updates_an_old_one() {
    ext.fs.touch "$TEST_DIR/n"; _rc=$?
    assert_eq 0 "$_rc"
    [ -f "$TEST_DIR/n" ] || fail "no file"
    touch -t 200001010000 "$TEST_DIR/n"
    ext.fs.mtime "$TEST_DIR/n" _a
    ext.fs.touch "$TEST_DIR/n"
    ext.fs.mtime "$TEST_DIR/n" _b
    [ "$_b" -gt "$_a" ] || fail "mtime not updated"
}

test_a_directory_that_is_not_there_is_status_1() {
    ext.fs.touch "$TEST_DIR/none/f" 2>/dev/null; _rc=$?
    assert_eq 1 "$_rc"
}

test_status_2_and_no_process_for_no_argument() {
    _stub_tool touch 'exit 0'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.fs.touch; _a=$?
    PATH=$_p
    assert_eq 2 "$_a"
    ! _ran touch || fail "touch was started for a bad argument"
}

# ---- performance ------------------------------------------------------------

test_t_sets_the_mtime_in_utc() {
    : > "$TEST_DIR/t"
    ext.fs.touch -t 200001020304.05 "$TEST_DIR/t"; _rc=$?
    assert_eq 0 "$_rc"
    _m=$(TZ=UTC0 ls -l "$TEST_DIR/t")
    case $_m in *"Jan  2  2000"*|*"Jan 2 2000"*) ;; *) fail "mtime: $_m" ;; esac
}

test_t_without_a_stamp_or_file_is_status_2() {
    ext.fs.touch -t; _a=$?
    ext.fs.touch -t 200001020304; _b=$?
    assert_eq 2 "$_a"; assert_eq 2 "$_b"
}

test_perf() {
    assert_perf 12000 30 'ext.fs.touch "$TEST_DIR/pf"'
}
