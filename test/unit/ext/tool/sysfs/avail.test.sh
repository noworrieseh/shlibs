# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.sysfs.avail

test_found_when_the_directory_exists() {
    mkdir -p "$TEST_DIR/dmi"
    __ext_tool_sysfs_dmi=$TEST_DIR/dmi
    ext.tool.sysfs.avail; _rc=$?
    unset __ext_tool_sysfs_dmi
    assert_eq 0 "$_rc"
}

test_missing_is_status_1() {
    __ext_tool_sysfs_dmi=$TEST_DIR/none
    ext.tool.sysfs.avail; _rc=$?
    unset __ext_tool_sysfs_dmi
    assert_eq 1 "$_rc"
}

test_perf() {
    assert_perf 3000 30 'ext.tool.sysfs.avail'
}
