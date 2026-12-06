# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.sys.username

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that runs BODY.  Call it before PATH is changed.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf "#!/bin/sh\n%s\n" "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

test_matches_id() {
    ext.sys.username v; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq "$(id -un)" "$v"
}

test_printed_when_there_is_no_outvar() {
    assert_eq "$(id -un)" "$(ext.sys.username)"
}

test_status_2_for_bad_arguments_and_no_process() {
    _stub_tool id 'echo started > "$0.ran"; echo me'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.sys.username 1bad; _a=$?
    ext.sys.username a b; _b=$?
    PATH=$_p
    assert_eq 22 "$_a$_b"
    [ ! -e "$TEST_DIR/bin/id.ran" ] || fail "id was started for a bad argument"
}

test_status_3_when_id_says_nothing_and_outvar_cleared() {
    _stub_tool id 'exit 1'
    _stub_tool perl 'exit 1'; _stub_tool python3 'exit 1'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    v=old
    ext.sys.username v; _rc=$?
    PATH=$_p
    assert_eq 3 "$_rc"
    assert_eq '' "$v"
}

test_falls_through_to_perl_or_python3_when_id_fails() {
    command -v perl >/dev/null 2>&1 || command -v python3 >/dev/null 2>&1 || return 0
    _stub_tool id 'exit 1'
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    v=old
    ext.sys.username v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    [ -n "$v" ] || fail "no answer"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 12000 30 'ext.sys.username t'
}
