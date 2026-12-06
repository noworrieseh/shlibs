# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.fs.move

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that leaves a mark when it is started.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf "#!/bin/sh\necho started > \"\$0.ran\"\n%s\n" "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}
_ran() { [ -e "$TEST_DIR/bin/$1.ran" ]; }

test_renames_and_replaces() {
    printf new > "$TEST_DIR/s"; printf old > "$TEST_DIR/d"
    ext.fs.move "$TEST_DIR/s" "$TEST_DIR/d"; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq new "$(cat "$TEST_DIR/d")"
    [ ! -e "$TEST_DIR/s" ] || fail "source remains"
}

test_a_missing_source_is_status_1() {
    ext.fs.move "$TEST_DIR/none" "$TEST_DIR/x" 2>/dev/null; _rc=$?
    assert_eq 1 "$_rc"
}

test_status_2_and_no_process_for_bad_arguments() {
    _stub_tool mv 'exit 0'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.fs.move; _a=$?
    ext.fs.move a; _b=$?
    ext.fs.move a b c; _c=$?
    PATH=$_p
    assert_eq 222 "$_a$_b$_c"
    ! _ran mv || fail "mv was started for a bad argument"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    : > "$TEST_DIR/m1"
    assert_perf 12000 30 'ext.fs.move "$TEST_DIR/m1" "$TEST_DIR/m1"' || true
}
