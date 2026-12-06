# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.fs.copy
# import: ext.fs

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that leaves a mark when it is started.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf "#!/bin/sh\necho started > \"\$0.ran\"\n%s\n" "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}
_ran() { [ -e "$TEST_DIR/bin/$1.ran" ]; }

test_copies_a_file() {
    printf data > "$TEST_DIR/s"
    ext.fs.copy "$TEST_DIR/s" "$TEST_DIR/d"; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq data "$(cat "$TEST_DIR/d")"
}

test_p_keeps_the_mode() {
    printf data > "$TEST_DIR/s"; chmod 640 "$TEST_DIR/s"
    ext.fs.copy -p "$TEST_DIR/s" "$TEST_DIR/d"
    ext.fs.mode "$TEST_DIR/d" _m
    assert_eq 640 "$_m"
}

test_a_copies_a_directory() {
    mkdir -p "$TEST_DIR/src/sub"; printf x > "$TEST_DIR/src/sub/f"
    ext.fs.copy -a "$TEST_DIR/src" "$TEST_DIR/dst"; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq x "$(cat "$TEST_DIR/dst/sub/f")"
}

test_a_missing_source_is_status_1() {
    ext.fs.copy "$TEST_DIR/none" "$TEST_DIR/d" 2>/dev/null; _rc=$?
    assert_eq 1 "$_rc"
}

test_status_2_and_no_process_for_bad_arguments() {
    _stub_tool cp 'exit 0'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.fs.copy; _a=$?
    ext.fs.copy a; _b=$?
    ext.fs.copy -p a; _c=$?
    ext.fs.copy -x a b; _d=$?
    ext.fs.copy a b c; _e=$?
    PATH=$_p
    assert_eq 22222 "$_a$_b$_c$_d$_e"
    ! _ran cp || fail "cp was started for a bad argument"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    printf x > "$TEST_DIR/s"
    assert_perf 12000 30 'ext.fs.copy "$TEST_DIR/s" "$TEST_DIR/d"'
}
