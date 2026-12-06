# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.fs.rmdir

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that leaves a mark when it is started.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf "#!/bin/sh\necho started > \"\$0.ran\"\n%s\n" "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}
_ran() { [ -e "$TEST_DIR/bin/$1.ran" ]; }

test_removes_an_empty_directory() {
    mkdir "$TEST_DIR/d"
    ext.fs.rmdir "$TEST_DIR/d"; _rc=$?
    assert_eq 0 "$_rc"
    [ ! -d "$TEST_DIR/d" ] || fail "directory remains"
}

test_a_full_or_missing_directory_is_status_1() {
    mkdir "$TEST_DIR/d"; : > "$TEST_DIR/d/f"
    ext.fs.rmdir "$TEST_DIR/d" 2>/dev/null; _a=$?
    ext.fs.rmdir "$TEST_DIR/none" 2>/dev/null; _b=$?
    assert_eq 11 "$_a$_b"
}

test_status_2_and_no_process_for_no_argument() {
    _stub_tool rmdir 'exit 0'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.fs.rmdir; _a=$?
    PATH=$_p
    assert_eq 2 "$_a"
    ! _ran rmdir || fail "rmdir was started for a bad argument"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 12000 30 'ext.fs.rmdir "$TEST_DIR/none" 2>/dev/null'
}
