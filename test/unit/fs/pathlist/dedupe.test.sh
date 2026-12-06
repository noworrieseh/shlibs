# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.pathlist

test_first_copy_kept() {
    L=/a:/b:/a:/c:/b/
    fs.pathlist.dedupe L
    assert_eq /a:/b:/c "$L"
}

test_empty_entries_count_once() {
    L=:/a::/b
    fs.pathlist.dedupe L
    assert_eq :/a:/b "$L"
}

test_status() {
    L=/a:/b
    assert_rc 1 "fs.pathlist.dedupe L"
    assert_eq /a:/b "$L"
    assert_rc 2 "fs.pathlist.dedupe 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    L=/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:/usr/bin
    assert_perf 1000 500 'L2=$L; fs.pathlist.dedupe L2'
}
