# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.python3.read

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that runs BODY.  Call it before PATH is
# changed: it needs mkdir and chmod.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

# _norm TEXT: the numbers on one line, one space apart.
_norm() { printf '%s\n' "$1" | tr '\n' ' ' | sed 's/  */ /g;s/^ //;s/ $//'; }

# The real tool is used when it is installed; the tests that need it return early otherwise.
_have() { command -v python3 >/dev/null 2>&1; }

# _file: sixteen bytes 0 to 15 followed by 'abcd'
_file() { printf '\000\001\002\003\004\005\006\007\010\011\012\013\014\015\016\017abcd' > "$TEST_DIR/f.bin"; }

test_standard_input_is_read_once_and_no_further() {
    _have || return 0
    printf 'abcdefgh' > "$TEST_DIR/s.txt"
    {
        ext.tool.python3.read '' '' '' 3 a
        ext.tool.python3.read '' '' '' 3 b
    } < "$TEST_DIR/s.txt"
    assert_eq '97 98 99' "$(_norm "$a")"
    assert_eq '100 101 102' "$(_norm "$b")"
}

test_a_descriptor_redirected_at_the_call() {
    _have || return 0
    printf 'xyz12' > "$TEST_DIR/d.txt"
    exec 7< "$TEST_DIR/d.txt"
    ext.tool.python3.read '' '' '' 3 a <&7
    ext.tool.python3.read '' '' '' 2 b <&7
    exec 7<&-
    assert_eq '120 121 122' "$(_norm "$a")"
    assert_eq '49 50' "$(_norm "$b")"
}

test_a_pipe_gives_what_has_come() {
    _have || return 0
    _o=$(printf 'abc' | ext.tool.python3.read '' '' '' 100)
    assert_eq '97 98 99' "$(_norm "$_o")"
}

test_a_file_at_an_offset_that_is_a_multiple_of_count() {
    _have || return 0
    _file
    ext.tool.python3.read "$TEST_DIR/f.bin" 8 '' 4 v; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq '8 9 10 11' "$(_norm "$v")"
    ext.tool.python3.read "$TEST_DIR/f.bin" 0 '' 4 v
    assert_eq '0 1 2 3' "$(_norm "$v")"
}

test_limit_keeps_fewer_of_the_bytes_that_came() {
    _have || return 0
    _file
    ext.tool.python3.read "$TEST_DIR/f.bin" '' 2 8 v
    assert_eq '0 1' "$(_norm "$v")"
}

test_a_short_last_block_and_the_end() {
    _have || return 0
    _file
    ext.tool.python3.read "$TEST_DIR/f.bin" 16 '' 8 v
    assert_eq '97 98 99 100' "$(_norm "$v")"
    ext.tool.python3.read "$TEST_DIR/f.bin" 32 '' 8 v; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq '' "$(_norm "$v")"
}

test_printed_when_there_is_no_outvar() {
    _have || return 0
    _file
    _o=$(ext.tool.python3.read "$TEST_DIR/f.bin" '' '' 2)
    assert_eq '0 1' "$(_norm "$_o")"
}

test_status_1_without_the_tool_and_outvar_cleared() {
    v=old
    _p=$PATH; PATH=/nonexistent
    ext.tool.python3.read /dev/null '' '' 4 v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_eq '' "$v"
}

test_status_2_for_a_wrong_argument_count() {
    ext.tool.python3.read a b c; _a=$?
    ext.tool.python3.read a b c d e f; _b=$?
    assert_eq 22 "$_a$_b"
}

test_any_offset_works() {
    _have || return 0
    _file
    ext.tool.python3.read "$TEST_DIR/f.bin" 5 3 4 v; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq '5 6 7' "$(_norm "$v")"
}

test_status_1_for_a_file_that_cannot_be_read_and_outvar_cleared() {
    _have || return 0
    v=old
    ext.tool.python3.read "$TEST_DIR/none" '' '' 4 v 2>/dev/null; _rc=$?
    assert_eq 1 "$_rc"
    assert_eq '' "$v"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    _have || return 0
    _file
    assert_perf 250000 10 'ext.tool.python3.read "$TEST_DIR/f.bin" 0 "" 16 t'
}
