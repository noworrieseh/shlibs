# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.fs.mkdir
# import: ext.fs

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that leaves a mark when it is started.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf "#!/bin/sh\necho started > \"\$0.ran\"\n%s\n" "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}
_ran() { [ -e "$TEST_DIR/bin/$1.ran" ]; }

test_makes_a_directory_and_an_existing_one_is_status_1() {
    ext.fs.mkdir "$TEST_DIR/d"; _a=$?
    ext.fs.mkdir "$TEST_DIR/d" 2>/dev/null; _b=$?
    assert_eq 01 "$_a$_b"
    [ -d "$TEST_DIR/d" ] || fail "no directory"
}

test_p_makes_parents_and_an_existing_one_is_fine() {
    ext.fs.mkdir -p "$TEST_DIR/a/b/c"; _a=$?
    ext.fs.mkdir -p "$TEST_DIR/a/b/c"; _b=$?
    assert_eq 00 "$_a$_b"
    [ -d "$TEST_DIR/a/b/c" ] || fail "no directory"
}

test_m_sets_the_mode() {
    ext.fs.mkdir -m 700 "$TEST_DIR/m"
    ext.fs.mode "$TEST_DIR/m" _m
    assert_eq 700 "$_m"
}

test_p_and_m_together() {
    ext.fs.mkdir -p -m 750 "$TEST_DIR/pm/x"
    ext.fs.mode "$TEST_DIR/pm/x" _m
    assert_eq 750 "$_m"
}

test_status_2_and_no_process_for_bad_arguments() {
    _stub_tool mkdir 'exit 0'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.fs.mkdir; _a=$?
    ext.fs.mkdir -p; _b=$?
    ext.fs.mkdir -m; _c=$?
    ext.fs.mkdir -m '' d; _d=$?
    ext.fs.mkdir -x d; _e=$?
    PATH=$_p
    assert_eq 22222 "$_a$_b$_c$_d$_e"
    ! _ran mkdir || fail "mkdir was started for a bad argument"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 12000 30 'ext.fs.mkdir -p "$TEST_DIR/pd"'
}
