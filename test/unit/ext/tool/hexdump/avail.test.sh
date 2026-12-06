# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.hexdump.avail

_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

test_available_on_the_normal_path() {
    command -v hexdump >/dev/null 2>&1 || return 0
    assert_rc 0 'ext.tool.hexdump.avail'
}

test_prints_nothing() {
    run 'ext.tool.hexdump.avail'
    assert_empty "$OUT"
    assert_empty "$ERR"
}

test_not_available_with_an_empty_path() {
    _p=$PATH; PATH=/nonexistent
    ext.tool.hexdump.avail; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
}

test_available_for_a_tool_found_in_a_path_directory() {
    _stub_tool hexdump 'exit 0'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.hexdump.avail; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 500 500 'ext.tool.hexdump.avail'
}
