# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.touch.touch

test_creates_a_missing_file_and_updates_an_existing_one() {
    ext.tool.touch.touch "$TEST_DIR/a"; _a=$?
    assert_eq 0 "$_a"
    [ -e "$TEST_DIR/a" ] || fail "not created"
    command touch -t 200001010000 "$TEST_DIR/a"
    ext.tool.touch.touch "$TEST_DIR/a"; _b=$?
    assert_eq 0 "$_b"
    case $(uname) in
        Darwin) _m=$(stat -f %m "$TEST_DIR/a") ;;
        *) _m=$(stat -c %Y "$TEST_DIR/a") ;;
    esac
    [ "$_m" -gt 946684800 ] || fail "mtime not updated"
}

test_no_touch_is_1() {
    mkdir -p "$TEST_DIR/empty"; _p=$PATH; PATH=$TEST_DIR/empty
    ext.tool.touch.touch x; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
}

test_status_2_for_no_file() {
    ext.tool.touch.touch; _a=$?
    assert_eq 2 "$_a"
}

test_perf() {
    assert_perf 12000 30 'ext.tool.touch.touch "$TEST_DIR/pp"'
}
