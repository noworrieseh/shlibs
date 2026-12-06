# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.text.lt

_stub() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

test_byte_order() {
    ext.text.lt B a; assert_eq 0 $?
    ext.text.lt a B; assert_eq 1 $?
    ext.text.lt 10 9; assert_eq 0 $?
}

test_bad_arguments_are_status_2() {
    ext.text.lt a; assert_eq 2 $?
}

test_no_tool_is_status_3() {
    mkdir -p "$TEST_DIR/empty"
    _p=$PATH; PATH=$TEST_DIR/empty
    ext.text.lt a b; _rc=$?
    PATH=$_p
    assert_eq 3 "$_rc"
}

test_the_setting_chooses_the_tool_order() {
    _stub expr 'exit 1'
    _stub awk 'exit 0'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.text.lt a b; _default=$?
    local SHLIBS_CFG_ext_text_lt='awk expr'
    ext.text.lt a b; _set=$?
    PATH=$_p
    assert_eq 10 "$_default$_set"
}

test_perf() {
    assert_perf 12000 30 'ext.text.lt a b'
}
