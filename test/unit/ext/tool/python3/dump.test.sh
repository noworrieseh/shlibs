# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.python3.dump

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

test_a_file_as_decimal_numbers() {
    _have || return 0
    printf '\001\000\377abc' > "$TEST_DIR/g.bin"
    ext.tool.python3.dump "$TEST_DIR/g.bin" '' '' v; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq '1 0 255 97 98 99' "$(_norm "$v")"
}

test_standard_input_when_there_is_no_file() {
    _have || return 0
    _o=$(printf 'AB\000' | ext.tool.python3.dump '' '' '')
    assert_eq '65 66 0' "$(_norm "$_o")"
}

test_offset_and_limit() {
    _have || return 0
    _file
    ext.tool.python3.dump "$TEST_DIR/f.bin" 14 3 v
    assert_eq '14 15 97' "$(_norm "$v")"
    ext.tool.python3.dump "$TEST_DIR/f.bin" '' 2 v
    assert_eq '0 1' "$(_norm "$v")"
    ext.tool.python3.dump "$TEST_DIR/f.bin" 18 '' v
    assert_eq '99 100' "$(_norm "$v")"
}

test_a_long_input_is_all_there() {
    _have || return 0
    _file
    ext.tool.python3.dump "$TEST_DIR/f.bin" '' '' v
    assert_eq '0 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 97 98 99 100' "$(_norm "$v")"
}

test_printed_when_there_is_no_outvar() {
    _have || return 0
    _file
    _o=$(ext.tool.python3.dump "$TEST_DIR/f.bin" '' 2)
    assert_eq '0 1' "$(_norm "$_o")"
}

test_status_1_for_a_file_the_tool_cannot_read_and_outvar_cleared() {
    _have || return 0
    v=old
    ext.tool.python3.dump "$TEST_DIR/none" '' '' v 2>/dev/null; _rc=$?
    assert_eq 1 "$_rc"
    assert_eq '' "$v"
}

test_nothing_is_printed_on_failure() {
    _have || return 0
    run 'ext.tool.python3.dump /nonexistent/x "" ""'
    assert_eq 1 "$RC"
    assert_empty "$OUT"
    assert_empty "$ERR"
}

test_status_1_without_the_tool_and_outvar_cleared() {
    v=old
    _p=$PATH; PATH=/nonexistent
    ext.tool.python3.dump /dev/null '' '' v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_eq '' "$v"
}

test_status_2_for_a_wrong_argument_count() {
    ext.tool.python3.dump a b; _a=$?
    ext.tool.python3.dump a b c d e; _b=$?
    assert_eq 22 "$_a$_b"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    _have || return 0
    _file
    assert_perf 250000 10 'ext.tool.python3.dump "$TEST_DIR/f.bin" "" 16 t'
}
