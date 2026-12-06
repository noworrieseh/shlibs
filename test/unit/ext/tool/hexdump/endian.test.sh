# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.hexdump.endian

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
_have() { command -v hexdump >/dev/null 2>&1; }

# _file: sixteen bytes 0 to 15 followed by 'abcd'
_file() { printf '\000\001\002\003\004\005\006\007\010\011\012\013\014\015\016\017abcd' > "$TEST_DIR/f.bin"; }

test_little_or_big_on_this_machine() {
    _have || return 0
    ext.tool.hexdump.endian v; _rc=$?
    assert_eq 0 "$_rc"
    case $v in little|big) ;; *) fail "unexpected: $v" ;; esac
}

test_printed_when_there_is_no_outvar() {
    _have || return 0
    _o=$(ext.tool.hexdump.endian)
    case $_o in little|big) ;; *) fail "unexpected: $_o" ;; esac
}

test_a_big_endian_answer() {
    _stub_tool hexdump 'echo "0100"'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.hexdump.endian v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq big "$v"
}

test_status_1_for_any_other_answer_and_outvar_cleared() {
    _stub_tool hexdump 'echo "9999"'
    _p=$PATH; PATH=$TEST_DIR/bin
    v=old
    ext.tool.hexdump.endian v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_eq '' "$v"
}

test_status_1_without_the_tool() {
    _p=$PATH; PATH=/nonexistent
    v=old
    ext.tool.hexdump.endian v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_eq '' "$v"
}

test_status_2_for_too_many_arguments() {
    ext.tool.hexdump.endian a b; _a=$?
    assert_eq 2 "$_a"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    _have || return 0
    assert_perf 10000 30 'ext.tool.hexdump.endian t'
}
