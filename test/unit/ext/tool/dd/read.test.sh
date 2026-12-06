# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.dd.read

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
_have() { command -v dd >/dev/null 2>&1 && command -v od >/dev/null 2>&1; }

# _file: sixteen bytes 0 to 15 followed by 'abcd'
_file() { printf '\000\001\002\003\004\005\006\007\010\011\012\013\014\015\016\017abcd' > "$TEST_DIR/f.bin"; }

test_standard_input_is_read_once_and_no_further() {
    _have || return 0
    printf 'abcdefgh' > "$TEST_DIR/s.txt"
    {
        ext.tool.dd.read '' '' '' 3 a
        ext.tool.dd.read '' '' '' 3 b
    } < "$TEST_DIR/s.txt"
    assert_eq '97 98 99' "$(_norm "$a")"
    assert_eq '100 101 102' "$(_norm "$b")"
}

test_a_descriptor_redirected_at_the_call() {
    _have || return 0
    printf 'xyz12' > "$TEST_DIR/d.txt"
    exec 7< "$TEST_DIR/d.txt"
    ext.tool.dd.read '' '' '' 3 a <&7
    ext.tool.dd.read '' '' '' 2 b <&7
    exec 7<&-
    assert_eq '120 121 122' "$(_norm "$a")"
    assert_eq '49 50' "$(_norm "$b")"
}

test_a_pipe_gives_what_has_come() {
    _have || return 0
    _o=$(printf 'abc' | ext.tool.dd.read '' '' '' 100)
    assert_eq '97 98 99' "$(_norm "$_o")"
}

test_a_file_at_an_offset_that_is_a_multiple_of_count() {
    _have || return 0
    _file
    ext.tool.dd.read "$TEST_DIR/f.bin" 8 '' 4 v; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq '8 9 10 11' "$(_norm "$v")"
    ext.tool.dd.read "$TEST_DIR/f.bin" 0 '' 4 v
    assert_eq '0 1 2 3' "$(_norm "$v")"
}

test_limit_keeps_fewer_of_the_bytes_that_came() {
    _have || return 0
    _file
    ext.tool.dd.read "$TEST_DIR/f.bin" '' 2 8 v
    assert_eq '0 1' "$(_norm "$v")"
}

test_a_short_last_block_and_the_end() {
    _have || return 0
    _file
    ext.tool.dd.read "$TEST_DIR/f.bin" 16 '' 8 v
    assert_eq '97 98 99 100' "$(_norm "$v")"
    ext.tool.dd.read "$TEST_DIR/f.bin" 32 '' 8 v; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq '' "$(_norm "$v")"
}

test_printed_when_there_is_no_outvar() {
    _have || return 0
    _file
    _o=$(ext.tool.dd.read "$TEST_DIR/f.bin" '' '' 2)
    assert_eq '0 1' "$(_norm "$_o")"
}

test_status_1_without_the_tool_and_outvar_cleared() {
    v=old
    _p=$PATH; PATH=/nonexistent
    ext.tool.dd.read /dev/null '' '' 4 v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_eq '' "$v"
}

test_status_2_for_a_wrong_argument_count() {
    ext.tool.dd.read a b c; _a=$?
    ext.tool.dd.read a b c d e f; _b=$?
    assert_eq 22 "$_a$_b"
}

# dd skips whole blocks: an offset that is not a multiple of COUNT is one it cannot answer, and no process is started.
test_status_1_for_an_offset_that_is_not_a_multiple_of_count() {
    _have || return 0
    _file
    v=old
    ext.tool.dd.read "$TEST_DIR/f.bin" 5 '' 4 v; _rc=$?
    assert_eq 1 "$_rc"
    assert_eq '' "$v"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    _have || return 0
    _file
    assert_perf 10000 30 'ext.tool.dd.read "$TEST_DIR/f.bin" 0 "" 16 t'
}
