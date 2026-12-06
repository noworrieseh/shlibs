# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.tr.tagsplit

test_each_tag_starts_a_line_and_cr_is_dropped() {
    printf 'a<b>\r\nc<d>' > "$TEST_DIR/h"
    _o=$(ext.tool.tr.tagsplit "$TEST_DIR/h")
    _e=$(printf 'a\nb> c\nd>')
    assert_eq "$_e" "$_o"
}

test_wrong_argument_count_is_status_2() {
    ext.tool.tr.tagsplit; assert_eq 2 $?
}

test_perf() {
    printf '<a href=x>y</a>' > "$TEST_DIR/h"
    assert_perf 12000 30 'ext.tool.tr.tagsplit "$TEST_DIR/h" >/dev/null'
}
