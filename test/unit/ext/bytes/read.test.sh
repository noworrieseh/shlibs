# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.bytes.read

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

test_standard_input_is_read_once_and_no_further() {
    printf 'abcdefgh' > "$TEST_DIR/s.txt"
    {
        ext.bytes.read 3 a
        ext.bytes.read 3 b
    } < "$TEST_DIR/s.txt"
    assert_eq '97 98 99' "$(_norm "$a")"
    assert_eq '100 101 102' "$(_norm "$b")"
}

test_a_descriptor_redirected_at_the_call() {
    printf 'xyz12' > "$TEST_DIR/d.txt"
    exec 7< "$TEST_DIR/d.txt"
    ext.bytes.read 3 a <&7
    ext.bytes.read 2 b <&7
    exec 7<&-
    assert_eq '120 121 122' "$(_norm "$a")"
    assert_eq '49 50' "$(_norm "$b")"
}

test_a_pipe_gives_what_has_come() {
    _o=$(printf 'abc' | ext.bytes.read 100)
    assert_eq '97 98 99' "$(_norm "$_o")"
}

test_a_file_at_an_offset_that_is_a_multiple_of_count() {
    _file
    ext.bytes.read -f "$TEST_DIR/f.bin" -j 8 4 v; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq '8 9 10 11' "$(_norm "$v")"
}

test_a_file_at_any_offset() {
    command -v perl >/dev/null 2>&1 || command -v python3 >/dev/null 2>&1 || return 0
    _file
    ext.bytes.read -f "$TEST_DIR/f.bin" -j 5 -N 3 4 v; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq '5 6 7' "$(_norm "$v")"
}

test_limit_keeps_fewer_of_the_bytes_that_came() {
    _file
    ext.bytes.read -f "$TEST_DIR/f.bin" -N 2 8 v
    assert_eq '0 1' "$(_norm "$v")"
}

test_a_short_last_block_and_the_end() {
    _file
    ext.bytes.read -f "$TEST_DIR/f.bin" -j 16 8 v
    assert_eq '97 98 99 100' "$(_norm "$v")"
    ext.bytes.read -f "$TEST_DIR/f.bin" -j 32 8 v; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq '' "$(_norm "$v")"
}

test_leading_zeros_are_not_octal() {
    printf '0123456789abcdef' > "$TEST_DIR/g.bin"
    ext.bytes.read -f "$TEST_DIR/g.bin" -j 010 -N 02 010 v
    assert_eq '97 98' "$(_norm "$v")"
}

test_printed_when_there_is_no_outvar() {
    _file
    _o=$(ext.bytes.read -f "$TEST_DIR/f.bin" 2)
    assert_eq '0 1' "$(_norm "$_o")"
}

test_status_3_for_a_missing_file_a_directory_and_outvar_cleared() {
    v=old
    ext.bytes.read -f "$TEST_DIR/none" 4 v; _a=$?
    assert_eq '' "$v"
    ext.bytes.read -f "$TEST_DIR" 4 v; _b=$?
    assert_eq 33 "$_a$_b"
}

test_status_2_for_bad_arguments_and_no_process() {
    _stub_all
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.bytes.read; _a=$?
    ext.bytes.read 0 v; _b=$?
    ext.bytes.read 000 v; _c=$?
    ext.bytes.read 4x v; _d=$?
    ext.bytes.read -N 0 4 v; _e=$?
    ext.bytes.read -j 4 4 v; _f=$?
    ext.bytes.read -x 4 v; _g=$?
    ext.bytes.read 4 1bad; _h=$?
    ext.bytes.read 4 a b; _i=$?
    PATH=$_p
    assert_eq 222222222 "$_a$_b$_c$_d$_e$_f$_g$_h$_i"
    _none_ran
}

# ---- the order of the tools ------------------------------------------------------

# od and hexdump are not read tools: they read ahead on a pipe.
test_od_and_hexdump_are_never_started() {
    _stub_tool od 'echo started > "$0.ran"'
    _stub_tool hexdump 'echo started > "$0.ran"'
    _stub_tool perl 'echo "5 6"'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.bytes.read 4 v
    PATH=$_p
    [ ! -e "$TEST_DIR/bin/od.ran" ] && [ ! -e "$TEST_DIR/bin/hexdump.ran" ] || fail "od or hexdump was started"
    assert_eq '5 6' "$(_norm "$v")"
}

test_dd_is_first_and_a_failing_tool_hands_over() {
    _stub_tool dd 'printf abcd'
    _stub_tool od 'exit 1'
    _stub_tool perl 'echo "5 6"'
    _stub_tool python3 'echo "9"'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.bytes.read 4 v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq '5 6' "$(_norm "$v")"
}

test_status_1_when_every_tool_fails_and_outvar_cleared() {
    for _t in dd od perl python3; do _stub_tool "$_t" 'exit 1'; done
    _p=$PATH; PATH=$TEST_DIR/bin
    v=old
    ext.bytes.read 4 v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_eq '' "$v"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    _file
    assert_perf 12000 30 'ext.bytes.read -f "$TEST_DIR/f.bin" -j 0 16 t'
}
