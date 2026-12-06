# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.text.match

test_match_and_text() {
    ext.text.match 'ab+' 'xabbby' _o; _rc=$?
    assert_eq 0 "$_rc"; assert_eq abbb "$_o"
}

test_no_match_is_1_and_clears() {
    _o=stale
    ext.text.match 'ab+' 'xyz' _o; _rc=$?
    assert_eq 1 "$_rc"; assert_eq '' "$_o"
}

test_ignore_case() {
    ext.text.match -i 'ab' 'xABy' _o
    assert_eq AB "$_o"
}

test_an_ere_the_tool_cannot_compile_is_status_2() {
    ext.text.match 'a(' 'abc' _o 2>/dev/null; _rc=$?
    assert_eq 2 "$_rc"
}

test_bad_arguments_are_status_2_and_start_nothing() {
    mkdir -p "$TEST_DIR/bin"; printf '#!/bin/sh\necho started > "$0.ran"\n' > "$TEST_DIR/bin/awk"; chmod +x "$TEST_DIR/bin/awk"
    _p=$PATH; PATH=$TEST_DIR/bin:$_p
    ext.text.match a; _a=$?
    ext.text.match a b 'bad name'; _b=$?
    PATH=$_p
    assert_eq 2 "$_a"; assert_eq 2 "$_b"
    [ ! -e "$TEST_DIR/bin/awk.ran" ] || fail "awk was started for a bad argument"
}

test_no_tool_is_status_3() {
    mkdir -p "$TEST_DIR/empty"; _o=stale
    _p=$PATH; PATH=$TEST_DIR/empty
    ext.text.match a a _o; _rc=$?
    PATH=$_p
    assert_eq 3 "$_rc"; assert_eq '' "$_o"
}

test_perf() {
    assert_perf 12000 30 'ext.text.match b abc _o'
}
