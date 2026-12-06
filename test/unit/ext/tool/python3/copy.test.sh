# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.python3.copy

_have() { command -v python3 >/dev/null 2>&1; }

test_one_read_raw_and_the_count() {
    _have || return 0
    printf '\000ab\377cdef' > "$TEST_DIR/in"
    ext.tool.python3.copy 4 n < "$TEST_DIR/in" > "$TEST_DIR/out"; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq 4 "$n"
    printf '\000ab\377' > "$TEST_DIR/want"
    cmp -s "$TEST_DIR/want" "$TEST_DIR/out" || fail "the copy is not the first four bytes"
}

test_nothing_past_the_block_is_taken() {
    _have || return 0
    printf 'abcdefgh' > "$TEST_DIR/in"
    {
        ext.tool.python3.copy 3 a
        ext.tool.python3.copy 3 b
    } < "$TEST_DIR/in" > "$TEST_DIR/out"
    assert_eq '33' "$a$b"
    assert_eq abcdef "$(cat "$TEST_DIR/out")"
}

test_zero_at_the_end_of_the_data() {
    _have || return 0
    n=old
    ext.tool.python3.copy 4 n < /dev/null > "$TEST_DIR/out"; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq 0 "$n"
}

test_status_1_without_the_tool_and_gotvar_cleared() {
    n=old
    _p=$PATH; PATH=/nonexistent
    ext.tool.python3.copy 3 n; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_eq '' "$n"
}

test_status_2_for_a_wrong_argument_count() {
    ext.tool.python3.copy 3; _a=$?
    ext.tool.python3.copy 3 n x; _b=$?
    assert_eq 22 "$_a$_b"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    _have || return 0
    printf 'abcdefghijklmnop' > "$TEST_DIR/in"
    assert_perf 60000 20 'ext.tool.python3.copy 16 t < "$TEST_DIR/in" > /dev/null'
}
