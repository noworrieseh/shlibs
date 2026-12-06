# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.perl.sleep

_have() { command -v perl >/dev/null 2>&1; }

test_waits_for_a_fraction_of_a_second() {
    _have || return 0
    ext.tool.perl.sleep 0.1; _rc=$?
    assert_eq 0 "$_rc"
}

test_status_1_without_the_tool() {
    mkdir -p "$TEST_DIR/empty"
    _p=$PATH; PATH=$TEST_DIR/empty
    ext.tool.perl.sleep 0.1; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
}

test_status_2_for_the_wrong_argument_count() {
    ext.tool.perl.sleep; _rc=$?
    assert_eq 2 "$_rc"
}

test_perf() {
    _have || return 0
    assert_perf 60000 20 'ext.tool.perl.sleep 0'
}
