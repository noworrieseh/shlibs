# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.python3

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that runs BODY.  Call it before PATH is changed.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

test_long_bit_when_sysconf_knows_it() {
    command -v python3 >/dev/null 2>&1 || return 0
    _o=stale
    ext.tool.python3.long_bit _o; _rc=$?
    if [ "$_rc" = 0 ]; then
        # getconf is the reference where both exist (Linux); some systems have no SC_LONG_BIT.
        if command -v getconf >/dev/null 2>&1; then assert_eq "$(getconf LONG_BIT)" "$_o"; fi
    else
        assert_eq 1 "$_rc"; assert_eq '' "$_o"
    fi
}

test_the_name_reaches_the_tool_and_can_be_printed() {
    _stub_tool python3 'printf "%s" "$4" > "$0.arg"; printf 64'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.python3.long_bit v; _rc=$?
    _printed=$(ext.tool.python3.long_bit)
    PATH=$_p
    assert_eq 0 "$_rc"; assert_eq 64 "$v"
    assert_eq 64 "$_printed"
    assert_eq LONG_BIT "$(cat "$TEST_DIR/bin/python3.arg")"
}

test_status_1_when_missing_or_silent_and_outvar_cleared() {
    mkdir -p "$TEST_DIR/empty"
    _stub_tool python3 'exit 1'
    _p=$PATH; v=old
    PATH=$TEST_DIR/empty; ext.tool.python3.long_bit v; _a=$?
    PATH=$TEST_DIR/bin; v=old; ext.tool.python3.long_bit v; _b=$?
    PATH=$_p
    assert_eq 11 "$_a$_b"; assert_eq '' "$v"
}

test_status_2_for_bad_arguments_and_no_process() {
    _stub_tool python3 'echo started > "$0.ran"; echo 64'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.python3.long_bit v extra; _a=$?
    ext.tool.python3.long_bit 1bad; _b=$?
    __ext_tool_python3_getconf LONG_BIT v extra extra2; _c=$?
    PATH=$_p
    assert_eq 222 "$_a$_b$_c"
    [ ! -e "$TEST_DIR/bin/python3.ran" ] || fail "python3 was started for a bad argument"
}

test_perf() {
    _stub_tool python3 'echo 64'
    _p=$PATH; PATH=$TEST_DIR/bin
    assert_perf 60000 20 'ext.tool.python3.long_bit t'
    PATH=$_p
}
