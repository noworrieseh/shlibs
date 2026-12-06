# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.sleep.avail

test_found_when_on_path() {
    mkdir -p "$TEST_DIR/bin"; printf '#!/bin/sh\n' > "$TEST_DIR/bin/sleep"; chmod +x "$TEST_DIR/bin/sleep"
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.sleep.avail; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
}

test_missing_is_status_1() {
    mkdir -p "$TEST_DIR/empty"
    _p=$PATH; PATH=$TEST_DIR/empty
    ext.tool.sleep.avail; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
}

test_perf() {
    assert_perf 3000 30 'ext.tool.sleep.avail'
}
