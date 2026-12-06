# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.touch.touch

test_creates_and_with_t_sets_the_time_in_utc() {
    ext.tool.touch.touch "$TEST_DIR/a"; _a=$?
    ext.tool.touch.touch -t 200001010000 "$TEST_DIR/b"; _b=$?
    assert_eq 00 "$_a$_b"
    [ -e "$TEST_DIR/a" ] && [ -e "$TEST_DIR/b" ] || fail "not created"
    case $(uname) in
        Darwin) _m=$(stat -f %m "$TEST_DIR/b") ;;
        *) _m=$(stat -c %Y "$TEST_DIR/b") ;;
    esac
    assert_eq 946684800 "$_m"
}

test_no_touch_is_1() {
    mkdir -p "$TEST_DIR/empty"; _p=$PATH; PATH=$TEST_DIR/empty
    ext.tool.touch.touch x; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
}

test_status_2_for_no_file() {
    ext.tool.touch.touch; _a=$?
    ext.tool.touch.touch -t 200001010000; _b=$?
    assert_eq 22 "$_a$_b"
}

test_perf() {
    assert_perf 12000 30 'ext.tool.touch.touch "$TEST_DIR/pp"'
}
