# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.dd.copy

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
_have() { command -v dd >/dev/null 2>&1; }

# _file: sixteen bytes 0 to 15 followed by 'abcd'
_file() { printf '\000\001\002\003\004\005\006\007\010\011\012\013\014\015\016\017abcd' > "$TEST_DIR/f.bin"; }

test_one_block_raw_and_the_count() {
    _have || return 0
    printf '\000ab\377cdef' > "$TEST_DIR/in"
    ext.tool.dd.copy 4 n < "$TEST_DIR/in" > "$TEST_DIR/out"; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq 4 "$n"
    printf '\000ab\377' > "$TEST_DIR/want"
    cmp -s "$TEST_DIR/want" "$TEST_DIR/out" || fail "the copy is not the first four bytes"
}

test_nothing_past_the_block_is_taken() {
    _have || return 0
    printf 'abcdefgh' > "$TEST_DIR/in"
    {
        ext.tool.dd.copy 3 a
        ext.tool.dd.copy 3 b
    } < "$TEST_DIR/in" > "$TEST_DIR/out"
    assert_eq '33' "$a$b"
    assert_eq abcdef "$(cat "$TEST_DIR/out")"
}

test_a_short_read_is_counted_and_zero_is_the_end() {
    _have || return 0
    printf 'xy' > "$TEST_DIR/in"
    ext.tool.dd.copy 100 n < "$TEST_DIR/in" > "$TEST_DIR/out"
    assert_eq 2 "$n"
    n=old
    ext.tool.dd.copy 4 n < /dev/null > "$TEST_DIR/out"; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq 0 "$n"
}

test_a_descriptor_redirected_at_the_call() {
    _have || return 0
    printf 'xyz12' > "$TEST_DIR/in"
    exec 7< "$TEST_DIR/in"
    ext.tool.dd.copy 3 a <&7 > "$TEST_DIR/o1"
    ext.tool.dd.copy 3 b <&7 > "$TEST_DIR/o2"
    exec 7<&-
    assert_eq 'xyz' "$(cat "$TEST_DIR/o1")"
    assert_eq '12' "$(cat "$TEST_DIR/o2")"
    assert_eq '32' "$a$b"
}

test_descriptor_4_is_in_use_outside() {
    _have || return 0
    printf 'abc' > "$TEST_DIR/in"
    printf 'keep' > "$TEST_DIR/four"
    exec 4< "$TEST_DIR/four"
    ext.tool.dd.copy 3 n < "$TEST_DIR/in" > "$TEST_DIR/out"
    read -r _l <&4
    exec 4<&-
    assert_eq keep "$_l"
    assert_eq abc "$(cat "$TEST_DIR/out")"
}

test_nothing_of_the_report_leaks() {
    _have || return 0
    printf 'abc' > "$TEST_DIR/in"
    ext.tool.dd.copy 3 n < "$TEST_DIR/in" > "$TEST_DIR/out" 2> "$TEST_DIR/err"
    assert_eq '' "$(cat "$TEST_DIR/err")"
}

test_status_1_without_the_tool_and_gotvar_cleared() {
    n=old
    _p=$PATH; PATH=/nonexistent
    ext.tool.dd.copy 3 n; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_eq '' "$n"
}

test_status_2_for_a_wrong_argument_count() {
    ext.tool.dd.copy 3; _a=$?
    ext.tool.dd.copy 3 n x; _b=$?
    assert_eq 22 "$_a$_b"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    _have || return 0
    printf 'abcdefghijklmnop' > "$TEST_DIR/in"
    assert_perf 10000 30 'ext.tool.dd.copy 16 t < "$TEST_DIR/in" > /dev/null'
}
