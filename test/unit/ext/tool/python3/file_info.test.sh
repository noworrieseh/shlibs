# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.python3

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that runs BODY.  Call it before PATH is changed.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

_have() { command -v python3 >/dev/null 2>&1 && python3 -c 'import os; os.stat(".").st_birthtime' >/dev/null 2>&1; }

test_sixteen_words_for_a_file() {
    _have || return 0
    printf 12345 > "$TEST_DIR/a"; chmod 640 "$TEST_DIR/a"
    ext.tool.python3.file_info "$TEST_DIR/a" _o; _rc=$?
    assert_eq 0 "$_rc"
    eval "set -- $_o"
    assert_eq 16 "$#"; assert_eq file "$1"; assert_eq 0640 "$2"; assert_eq 5 "$3"
}

test_a_symlink_is_described_itself_unless_L() {
    _have || return 0
    : > "$TEST_DIR/a"; ln -s a "$TEST_DIR/l"
    ext.tool.python3.file_info "$TEST_DIR/l" _o; eval "set -- $_o"; assert_eq link "$1"
    ext.tool.python3.file_info -L "$TEST_DIR/l" _o; eval "set -- $_o"; assert_eq file "$1"
}

test_a_directory_and_a_fifo() {
    _have || return 0
    mkdir "$TEST_DIR/d"; mkfifo "$TEST_DIR/f"
    ext.tool.python3.file_info "$TEST_DIR/d" _o; eval "set -- $_o"; assert_eq dir "$1"
    ext.tool.python3.file_info "$TEST_DIR/f" _o; eval "set -- $_o"; assert_eq fifo "$1"
}

test_no_such_file_is_status_3_and_clears_outvar() {
    command -v python3 >/dev/null 2>&1 || return 0
    _o=stale
    ext.tool.python3.file_info "$TEST_DIR/none" _o; _rc=$?
    assert_eq 3 "$_rc"; assert_eq '' "$_o"
}

test_status_1_when_missing_or_silent_and_outvar_cleared() {
    mkdir -p "$TEST_DIR/empty"
    _stub_tool python3 'exit 1'
    _p=$PATH; _o=stale
    PATH=$TEST_DIR/empty; ext.tool.python3.file_info a _o; _a=$?
    PATH=$TEST_DIR/bin; _o=stale; ext.tool.python3.file_info -L a _o; _b=$?
    PATH=$_p
    assert_eq 11 "$_a$_b"; assert_eq '' "$_o"
}

test_status_2_for_bad_arguments_and_no_process() {
    _stub_tool python3 'echo started > "$0.ran"; echo x'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.python3.file_info a _o extra; _a=$?
    ext.tool.python3.file_info -L a 1bad; _b=$?
    __ext_tool_python3_file_info a _o extra extra2; _c=$?
    PATH=$_p
    assert_eq 222 "$_a$_b$_c"
    [ ! -e "$TEST_DIR/bin/python3.ran" ] || fail "python3 was started for a bad argument"
}

test_perf() {
    _have || return 0
    : > "$TEST_DIR/p"
    assert_perf 60000 20 'ext.tool.python3.file_info "$TEST_DIR/p" _o'
}
