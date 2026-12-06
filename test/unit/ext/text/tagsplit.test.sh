# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.text.tagsplit

test_splits_before_each_tag_and_drops_cr_and_newlines() {
    printf 'a<b>\r\nc<d>' > "$TEST_DIR/h"
    _o=$(ext.text.tagsplit "$TEST_DIR/h")
    _e=$(printf 'a\nb> c\nd>')
    assert_eq "$_e" "$_o"
}

test_unreadable_file_is_status_1() {
    ext.text.tagsplit "$TEST_DIR/none" 2>/dev/null; _rc=$?
    assert_eq 1 "$_rc"
}

test_bad_arguments_are_status_2() {
    ext.text.tagsplit; _a=$?
    ext.text.tagsplit a b; _b=$?
    assert_eq 2 "$_a"; assert_eq 2 "$_b"
}

test_no_tool_is_status_3() {
    printf x > "$TEST_DIR/h"; mkdir -p "$TEST_DIR/empty"
    _p=$PATH; PATH=$TEST_DIR/empty
    ext.text.tagsplit "$TEST_DIR/h"; _rc=$?
    PATH=$_p
    assert_eq 3 "$_rc"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    printf '<a href=x>y</a>' > "$TEST_DIR/h"
    assert_perf 12000 30 'ext.text.tagsplit "$TEST_DIR/h" >/dev/null'
}
