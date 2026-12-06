# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.python3.cpus

_have() { command -v python3 >/dev/null 2>&1 && command -v getconf >/dev/null 2>&1; }

test_matches_getconf() {
    _have || return 0
    ext.tool.python3.cpus _o; _rc=$?
    assert_eq 0 "$_rc"; assert_eq "$(getconf _NPROCESSORS_ONLN)" "$_o"
}

test_status_1_without_the_tool() {
    mkdir -p "$TEST_DIR/empty"; _o=stale
    _p=$PATH; PATH=$TEST_DIR/empty
    ext.tool.python3.cpus _o; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"; assert_eq '' "$_o"
}

test_status_2_for_the_wrong_argument_count() {
    ext.tool.python3.cpus; _rc=$?
    assert_eq 2 "$_rc"
}

test_perf() {
    _have || return 0
    assert_perf 60000 20 'ext.tool.python3.cpus _o'
}
