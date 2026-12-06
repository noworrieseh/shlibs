# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.id.uid

test_matches_id() {
    ext.tool.id.uid v; _rc=$?
    assert_eq 0 "$_rc"; assert_eq "$(id -u)" "$v"
}

test_status_1_when_missing_or_not_a_number() {
    mkdir -p "$TEST_DIR/empty" "$TEST_DIR/bin"; printf '#!/bin/sh\necho x\n' > "$TEST_DIR/bin/id"; chmod +x "$TEST_DIR/bin/id"
    _p=$PATH; v=old
    PATH=$TEST_DIR/empty; ext.tool.id.uid v; _a=$?
    PATH=$TEST_DIR/bin; v=old; ext.tool.id.uid v; _b=$?
    PATH=$_p
    assert_eq 11 "$_a$_b"; assert_eq '' "$v"
}

test_status_2_for_a_wrong_argument_count() {
    ext.tool.id.uid; _a=$?
    ext.tool.id.uid a b; _b=$?
    assert_eq 22 "$_a$_b"
}

test_perf() {
    assert_perf 12000 30 'ext.tool.id.uid t'
}
