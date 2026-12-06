# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.sys.endian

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

test_little_or_big_on_this_machine() {
    ext.sys.endian v; _rc=$?
    assert_eq 0 "$_rc"
    case $v in little|big) ;; *) fail "unexpected: $v" ;; esac
}

test_printed_when_there_is_no_outvar() {
    _o=$(ext.sys.endian)
    case $_o in little|big) ;; *) fail "unexpected: $_o" ;; esac
}

test_status_2_for_bad_arguments_and_no_process() {
    _stub_all
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.sys.endian 1bad; _a=$?
    ext.sys.endian a b; _b=$?
    PATH=$_p
    assert_eq 22 "$_a$_b"
    _none_ran
}

test_od_is_first_and_a_failing_tool_hands_over() {
    _stub_tool od 'echo " 0100"'
    _stub_tool hexdump 'echo "0001"'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.sys.endian v
    PATH=$_p
    assert_eq big "$v"
    _stub_tool od 'exit 1'
    PATH=$TEST_DIR/bin
    ext.sys.endian v
    PATH=$_p
    assert_eq little "$v"
}

test_status_3_without_any_tool_and_outvar_cleared() {
    _p=$PATH; PATH=/nonexistent
    v=old
    ext.sys.endian v; _rc=$?
    PATH=$_p
    assert_eq 3 "$_rc"
    assert_eq '' "$v"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 12000 30 'ext.sys.endian t'
}
