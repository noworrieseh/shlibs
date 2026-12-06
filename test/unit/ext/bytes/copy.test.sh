# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.bytes.copy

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

test_one_block_raw_and_the_count() {
    printf '\000ab\377cdef' > "$TEST_DIR/in"
    ext.bytes.copy 4 n < "$TEST_DIR/in" > "$TEST_DIR/out"; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq 4 "$n"
    printf '\000ab\377' > "$TEST_DIR/want"
    cmp -s "$TEST_DIR/want" "$TEST_DIR/out" || fail "the copy is not the first four bytes"
}

test_nothing_past_the_block_is_taken() {
    printf 'abcdefgh' > "$TEST_DIR/in"
    {
        ext.bytes.copy 3 a
        ext.bytes.copy 3 b
    } < "$TEST_DIR/in" > "$TEST_DIR/out"
    assert_eq '33' "$a$b"
    assert_eq abcdef "$(cat "$TEST_DIR/out")"
}

test_zero_at_the_end_of_the_data() {
    n=old
    ext.bytes.copy 4 n < /dev/null > "$TEST_DIR/out"; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq 0 "$n"
}

test_leading_zeros_are_not_octal() {
    printf 'abcdefghijkl' > "$TEST_DIR/in"
    ext.bytes.copy 010 n < "$TEST_DIR/in" > "$TEST_DIR/out"
    assert_eq 10 "$n"
}

test_status_2_for_bad_arguments_and_no_process() {
    _stub_all
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.bytes.copy 0 n; _a=$?
    ext.bytes.copy 4x n; _b=$?
    ext.bytes.copy '' n; _c=$?
    ext.bytes.copy 4 1bad; _d=$?
    ext.bytes.copy 4; _e=$?
    ext.bytes.copy 4 a b; _f=$?
    PATH=$_p
    assert_eq 222222 "$_a$_b$_c$_d$_e$_f"
    _none_ran
}

# ---- the order of the tools ------------------------------------------------------

test_a_tool_without_a_report_hands_over_to_the_next() {
    _stub_tool dd 'exit 0'
    _stub_tool perl 'printf abc; echo "3 bytes" >&2'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.bytes.copy 9 n > "$TEST_DIR/out"; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq 3 "$n"
    assert_eq abc "$(cat "$TEST_DIR/out")"
}

test_status_1_when_no_tool_answers_and_gotvar_cleared() {
    for _t in dd perl python3; do _stub_tool "$_t" 'exit 1'; done
    _p=$PATH; PATH=$TEST_DIR/bin
    n=old
    ext.bytes.copy 4 n > "$TEST_DIR/out"; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_eq '' "$n"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    printf 'abcdefghijklmnop' > "$TEST_DIR/in"
    assert_perf 12000 30 'ext.bytes.copy 16 t < "$TEST_DIR/in" > /dev/null'
}
