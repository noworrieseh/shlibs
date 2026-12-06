# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.procfs.cpus

test_agrees_with_the_file() {
    ext.tool.procfs.avail || return 0
    ext.tool.procfs.cpus v; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq "$(grep -c '^processor' /proc/cpuinfo)" "$v"
}

test_status_2_for_a_wrong_argument_count() {
    ext.tool.procfs.cpus; _a=$?
    assert_eq 2 "$_a"
}

test_perf() {
    ext.tool.procfs.avail || return 0
    assert_perf 12000 30 'ext.tool.procfs.cpus t'
}
