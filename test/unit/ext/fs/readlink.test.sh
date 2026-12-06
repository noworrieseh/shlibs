# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.fs.readlink

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that leaves a mark when it is started.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf "#!/bin/sh\necho started > \"\$0.ran\"\n%s\n" "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}
_ran() { [ -e "$TEST_DIR/bin/$1.ran" ]; }

test_where_a_link_points() {
    ln -s target "$TEST_DIR/l"
    ext.fs.readlink "$TEST_DIR/l" v; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq target "$v"
    assert_eq target "$(ext.fs.readlink "$TEST_DIR/l")"
}

test_f_follows_every_link() {
    mkdir -p "$TEST_DIR/d"; : > "$TEST_DIR/d/f"
    ln -s d/f "$TEST_DIR/l"
    ext.fs.readlink -f "$TEST_DIR/l" v; _rc=$?
    assert_eq 0 "$_rc"
    case $v in */d/f) ;; *) fail "not resolved: $v" ;; esac
}

test_a_file_that_is_not_a_link_is_status_1_and_outvar_cleared() {
    : > "$TEST_DIR/f"
    v=old
    ext.fs.readlink "$TEST_DIR/f" v; _rc=$?
    assert_eq 1 "$_rc"
    assert_eq '' "$v"
}

test_status_2_and_no_process_for_bad_arguments() {
    _stub_tool readlink 'echo x'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.fs.readlink; _a=$?
    ext.fs.readlink -f; _b=$?
    ext.fs.readlink f 1bad; _c=$?
    ext.fs.readlink f v extra; _d=$?
    PATH=$_p
    assert_eq 2222 "$_a$_b$_c$_d"
    ! _ran readlink || fail "readlink was started for a bad argument"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    ln -s target "$TEST_DIR/l"
    assert_perf 12000 30 'ext.fs.readlink "$TEST_DIR/l" t'
}
