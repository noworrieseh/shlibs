# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.gnustat.avail

test_agrees_with_what_stat_takes() {
    if stat -c '%s' /dev/null >/dev/null 2>&1; then _e=0; else _e=1; fi
    ext.tool.gnustat.avail; _rc=$?
    assert_eq "$_e" "$_rc"
}

test_missing_stat_is_status_1() {
    mkdir -p "$TEST_DIR/empty"
    _p=$PATH; PATH=$TEST_DIR/empty
    ext.tool.gnustat.avail; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
}

test_perf() {
    assert_perf 3000 30 'ext.tool.gnustat.avail'
}
