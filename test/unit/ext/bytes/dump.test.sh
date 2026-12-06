# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.bytes.dump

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

test_a_file_as_decimal_numbers() {
    printf '\001\000\377abc' > "$TEST_DIR/g.bin"
    ext.bytes.dump -f "$TEST_DIR/g.bin" v; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq '1 0 255 97 98 99' "$(_norm "$v")"
}

test_standard_input_without_f() {
    _o=$(printf 'AB\000' | ext.bytes.dump)
    assert_eq '65 66 0' "$(_norm "$_o")"
}

test_offset_and_limit() {
    _file
    ext.bytes.dump -f "$TEST_DIR/f.bin" -j 14 -N 3 v
    assert_eq '14 15 97' "$(_norm "$v")"
    ext.bytes.dump -N 2 -f "$TEST_DIR/f.bin" v
    assert_eq '0 1' "$(_norm "$v")"
}

test_leading_zeros_are_not_octal() {
    _file
    ext.bytes.dump -f "$TEST_DIR/f.bin" -j 010 -N 02 v
    assert_eq '10 11' "$(_norm "$v")"
}

test_a_limit_of_0_is_empty_and_starts_nothing() {
    _stub_all
    _p=$PATH; PATH=$TEST_DIR/bin
    v=old
    ext.bytes.dump -f /dev/null -N 0 v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq '' "$v"
    _none_ran
}

test_printed_when_there_is_no_outvar() {
    _file
    _o=$(ext.bytes.dump -f "$TEST_DIR/f.bin" -N 2)
    assert_eq '0 1' "$(_norm "$_o")"
}

test_options_may_end_with_double_dash() {
    _file
    ext.bytes.dump -f "$TEST_DIR/f.bin" -N 1 -- v
    assert_eq '0' "$(_norm "$v")"
}

test_status_3_for_a_missing_file_a_directory_and_outvar_cleared() {
    v=old
    ext.bytes.dump -f "$TEST_DIR/none" v; _a=$?
    assert_eq '' "$v"
    v=old
    ext.bytes.dump -f "$TEST_DIR" v; _b=$?
    assert_eq 33 "$_a$_b"
}

test_nothing_is_printed_on_failure() {
    run 'ext.bytes.dump -f /nonexistent/x'
    assert_eq 3 "$RC"
    assert_empty "$OUT"
    assert_empty "$ERR"
}

test_status_2_for_bad_arguments_and_no_process() {
    _stub_all
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.bytes.dump -x v; _a=$?
    ext.bytes.dump -N abc v; _b=$?
    ext.bytes.dump -f /dev/null -j 1.5 v; _c=$?
    ext.bytes.dump -N; _d=$?
    ext.bytes.dump -f; _e=$?
    ext.bytes.dump 1bad; _f=$?
    ext.bytes.dump a b; _g=$?
    ext.bytes.dump -j 3 v; _h=$?
    ext.bytes.dump -f '' v; _i=$?
    PATH=$_p
    assert_eq 222222222 "$_a$_b$_c$_d$_e$_f$_g$_h$_i"
    _none_ran
}

# ---- the order of the tools ------------------------------------------------------

test_od_is_first() {
    _stub_tool od 'echo " 7"'
    _stub_tool hexdump 'echo "8 "'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.bytes.dump -f /dev/null v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq '7' "$(_norm "$v")"
}

test_a_failing_tool_hands_over_to_the_next() {
    _stub_tool od 'exit 1'
    _stub_tool hexdump 'exit 1'
    _stub_tool perl 'echo "5 6"'
    _stub_tool python3 'echo "9"'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.bytes.dump -f /dev/null v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq '5 6' "$(_norm "$v")"
}

test_status_1_when_every_tool_fails_and_outvar_cleared() {
    for _t in od hexdump perl python3; do _stub_tool "$_t" 'exit 1'; done
    _p=$PATH; PATH=$TEST_DIR/bin
    v=old
    ext.bytes.dump -f /dev/null v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_eq '' "$v"
}

test_status_1_without_any_tool() {
    _p=$PATH; PATH=/nonexistent
    v=old
    ext.bytes.dump -f /dev/null v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
    assert_eq '' "$v"
}

test_the_setting_chooses_the_tool_order() {
    : > "$TEST_DIR/f"
    _stub_tool od 'echo started > "$0.ran"; exit 1'
    _stub_tool perl 'echo started > "$0.ran"; echo 1 2 3'
    rm -f "$TEST_DIR/bin/od.ran" "$TEST_DIR/bin/perl.ran"
    local SHLIBS_CFG_ext_bytes_dump='perl od'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.bytes.dump -f "$TEST_DIR/f" v; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
    assert_eq '1 2 3' "$(_norm "$v")"
    [ -e "$TEST_DIR/bin/perl.ran" ] || fail 'perl was not tried'
    [ ! -e "$TEST_DIR/bin/od.ran" ] || fail 'od was tried before perl'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    _file
    assert_perf 12000 30 'ext.bytes.dump -f "$TEST_DIR/f.bin" -N 16 t'
}
