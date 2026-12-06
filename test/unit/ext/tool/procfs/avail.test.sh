# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.procfs.avail

test_agrees_with_the_file() {
    ext.tool.procfs.avail; _rc=$?
    if [ -r /proc/cpuinfo ]; then assert_eq 0 "$_rc"; else assert_eq 1 "$_rc"; fi
}

test_perf() {
    assert_perf 3000 30 'ext.tool.procfs.avail'
}
