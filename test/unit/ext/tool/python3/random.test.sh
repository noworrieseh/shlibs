# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.python3.random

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

test_count_numbers_from_0_to_255() {
    _have || return 0
    ext.tool.python3.random 16 v; _rc=$?
    assert_eq 0 "$_rc"
    _w=$(_norm "$v")
    _c=$(printf '%s\n' "$_w" | tr ' ' '\n' | wc -l | tr -d ' ')
    _bad=$(printf '%s\n' "$_w" | tr ' ' '\n' | grep -vcE '^([0-9]|[1-9][0-9]|1[0-9][0-9]|2[0-4][0-9]|25[0-5])$')
    assert_eq 0 "$_bad" "every number is a byte"
    assert_eq 16 "$_c"
}

test_two_calls_differ() {
    _have || return 0
    ext.tool.python3.random 32 a
    ext.tool.python3.random 32 b
    [ "$(_norm "$a")" != "$(_norm "$b")" ] || fail "32 random bytes twice the same"
}

test_printed_when_there_is_no_outvar() {
    _have || return 0
    _o=$(ext.tool.python3.random 3)
    _c=$(_norm "$_o" | wc -w | tr -d ' ')
    assert_eq 3 "$_c"
}

test_status_1_without_the_tool_and_outvar_cleared() {
    v=old
    _p=$PATH; PATH=/nonexistent
    ext.tool.python3.random 4 v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_eq '' "$v"
}

test_status_2_for_a_wrong_argument_count() {
    ext.tool.python3.random; _a=$?
    ext.tool.python3.random 1 v x; _b=$?
    assert_eq 22 "$_a$_b"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    _have || return 0
    assert_perf 250000 10 'ext.tool.python3.random 16 t'
}
