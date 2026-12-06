# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.perl.avail

# _stub_tool NAME BODY: an executable $TEST_DIR/bin/NAME that runs BODY.  Call it before PATH is
# changed: it needs mkdir and chmod.
_stub_tool() {
    mkdir -p "$TEST_DIR/bin"
    printf '#!/bin/sh\n%s\n' "$2" > "$TEST_DIR/bin/$1"
    chmod +x "$TEST_DIR/bin/$1"
}

test_available_on_the_normal_path() {
    command -v perl >/dev/null 2>&1 || return 0
    assert_rc 0 'ext.tool.perl.avail'
}

test_prints_nothing() {
    run 'ext.tool.perl.avail'
    assert_empty "$OUT"
    assert_empty "$ERR"
}

test_not_available_without_perl() {
    _p=$PATH; PATH=/nonexistent
    ext.tool.perl.avail; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
}

test_available_for_a_perl_found_in_a_path_directory() {
    _stub_tool perl 'echo 1'
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.perl.avail; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 500 500 'ext.tool.perl.avail'
}
