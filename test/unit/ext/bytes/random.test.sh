# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.bytes.random

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that runs BODY.  Call it before PATH is
# changed: it needs mkdir and chmod.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

# _stub_all: every tool the topic may start leaves a mark when it is started
_stub_all() {
    for _t in od hexdump dd perl python3; do
        _stub_tool "$_t" 'echo started > "$0.ran"'
    done
}
_none_ran() {
    for _t in od hexdump dd perl python3; do
        [ ! -e "$TEST_DIR/bin/$_t.ran" ] || fail "$_t was started for a bad argument"
    done
}

# _norm TEXT: the numbers on one line, one space apart.
_norm() { printf '%s\n' "$1" | tr '\n' ' ' | sed 's/  */ /g;s/^ //;s/ $//'; }

# _file: sixteen bytes 0 to 15 followed by 'abcd'
_file() { printf '\000\001\002\003\004\005\006\007\010\011\012\013\014\015\016\017abcd' > "$TEST_DIR/f.bin"; }

test_count_numbers_from_0_to_255() {
    ext.bytes.random 16 v; _rc=$?
    assert_eq 0 "$_rc"
    _w=$(_norm "$v")
    _c=$(printf '%s\n' "$_w" | tr ' ' '\n' | wc -l | tr -d ' ')
    _bad=$(printf '%s\n' "$_w" | tr ' ' '\n' | grep -vcE '^([0-9]|[1-9][0-9]|1[0-9][0-9]|2[0-4][0-9]|25[0-5])$')
    assert_eq 0 "$_bad" "every number is a byte"
    assert_eq 16 "$_c"
}

test_two_calls_differ() {
    ext.bytes.random 32 a
    ext.bytes.random 32 b
    [ "$(_norm "$a")" != "$(_norm "$b")" ] || fail "32 random bytes twice the same"
}

test_printed_when_there_is_no_outvar() {
    _o=$(ext.bytes.random 3)
    _c=$(_norm "$_o" | wc -w | tr -d ' ')
    assert_eq 3 "$_c"
}

test_a_count_of_0_is_empty_and_starts_nothing() {
    _stub_all
    _p=$PATH; PATH=$TEST_DIR/bin
    v=old
    ext.bytes.random 000 v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq '' "$v"
    _none_ran
}

test_status_2_for_bad_arguments_and_no_process() {
    _stub_all
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.bytes.random; _a=$?
    ext.bytes.random 4x v; _b=$?
    ext.bytes.random '' v; _c=$?
    ext.bytes.random 4 1bad; _d=$?
    ext.bytes.random 4 a b; _e=$?
    PATH=$_p
    assert_eq 22222 "$_a$_b$_c$_d$_e"
    _none_ran
}

test_od_is_first_and_a_failing_tool_hands_over() {
    _stub_tool od 'exit 1'
    _stub_tool hexdump 'echo "1 2 3 "'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.bytes.random 3 v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq '1 2 3' "$(_norm "$v")"
}

test_status_1_without_any_tool_and_outvar_cleared() {
    _p=$PATH; PATH=/nonexistent
    v=old
    ext.bytes.random 4 v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_eq '' "$v"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 12000 30 'ext.bytes.random 16 t'
}
