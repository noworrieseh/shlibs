# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.chmod.avail

test_found_when_on_path() {
    mkdir -p "$TEST_DIR/bin"; printf '#!/bin/sh\n' > "$TEST_DIR/bin/chmod"; chmod +x "$TEST_DIR/bin/chmod"
    _p=$PATH; PATH=$TEST_DIR/bin
    ext.tool.chmod.avail; _rc=$?
    PATH=$_p
    assert_eq 0 "$_rc"
}

test_missing_is_status_1() {
    mkdir -p "$TEST_DIR/empty"
    _p=$PATH; PATH=$TEST_DIR/empty
    ext.tool.chmod.avail; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
}

test_perf() {
    assert_perf 3000 30 'ext.tool.chmod.avail'
}
