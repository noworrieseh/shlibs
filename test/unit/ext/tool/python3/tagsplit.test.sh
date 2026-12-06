# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.python3.tagsplit

_have() { command -v python3 >/dev/null 2>&1; }

test_each_tag_starts_a_line_and_newlines_become_blanks() {
    _have || return 0
    printf 'a<b>x\r\ny</b>' > "$TEST_DIR/f"
    _o=$(ext.tool.python3.tagsplit "$TEST_DIR/f")
    assert_eq "$(printf 'a\nb>x y\n/b>')" "$_o"
}

test_nul_bytes_are_dropped() {
    _have || return 0
    printf 'a\000b' > "$TEST_DIR/f"
    _o=$(ext.tool.python3.tagsplit "$TEST_DIR/f")
    assert_eq ab "$_o"
}

test_an_empty_file_gives_nothing() {
    _have || return 0
    : > "$TEST_DIR/f"
    _o=$(ext.tool.python3.tagsplit "$TEST_DIR/f"); _rc=$?
    assert_eq 0 "$_rc"; assert_eq '' "$_o"
}

test_status_1_without_the_tool() {
    mkdir -p "$TEST_DIR/empty"; : > "$TEST_DIR/f"
    _p=$PATH; PATH=$TEST_DIR/empty
    ext.tool.python3.tagsplit "$TEST_DIR/f"; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
}

test_status_2_for_the_wrong_argument_count() {
    ext.tool.python3.tagsplit; _rc=$?
    assert_eq 2 "$_rc"
}

test_perf() {
    _have || return 0
    printf '<a>x</a>' > "$TEST_DIR/f"
    assert_perf 40000 20 'ext.tool.python3.tagsplit "$TEST_DIR/f" >/dev/null'
}
