# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.fs.chmod
# import: ext.fs

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that leaves a mark when it is started.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf "#!/bin/sh\necho started > \"\$0.ran\"\n%s\n" "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}
_ran() { [ -e "$TEST_DIR/bin/$1.ran" ]; }

test_octal_and_symbolic_modes() {
    : > "$TEST_DIR/f"
    ext.fs.chmod 640 "$TEST_DIR/f"; _a=$?
    ext.fs.mode "$TEST_DIR/f" _m
    assert_eq 0 "$_a"
    assert_eq 640 "$_m"
    ext.fs.chmod u+x "$TEST_DIR/f"
    ext.fs.mode "$TEST_DIR/f" _m
    assert_eq 740 "$_m"
}

test_a_symbolic_mode_that_starts_with_a_hyphen() {
    : > "$TEST_DIR/f"; chmod 755 "$TEST_DIR/f"
    ext.fs.chmod -x "$TEST_DIR/f"
    ext.fs.mode "$TEST_DIR/f" _m
    assert_eq 644 "$_m"
}

test_a_missing_file_is_status_1() {
    ext.fs.chmod 644 "$TEST_DIR/none" 2>/dev/null; _rc=$?
    assert_eq 1 "$_rc"
}

test_status_2_and_no_process_for_bad_arguments() {
    _stub_tool chmod 'exit 0'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.fs.chmod; _a=$?
    ext.fs.chmod 644; _b=$?
    ext.fs.chmod '' f; _c=$?
    PATH=$_p
    assert_eq 222 "$_a$_b$_c"
    ! _ran chmod || fail "chmod was started for a bad argument"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    : > "$TEST_DIR/f"
    assert_perf 12000 30 'ext.fs.chmod 644 "$TEST_DIR/f"'
}
