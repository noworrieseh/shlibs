# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.pathlist

test_contains() {
    L=/a:/b/:/c
    assert_ok "fs.pathlist.contains L /a"
    assert_ok "fs.pathlist.contains L /b"
    assert_ok "fs.pathlist.contains L /c/"
    assert_fails "fs.pathlist.contains L /d"
    assert_fails "fs.pathlist.contains L /"
}

test_empty_entry() {
    L=/a::/b
    assert_ok "fs.pathlist.contains L ''"
    L=/a:/b
    assert_fails "fs.pathlist.contains L ''"
}

test_unset_and_bad_name() {
    unset U
    assert_fails "fs.pathlist.contains U /a"
    assert_rc 2 "fs.pathlist.contains 'bad name' /a"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    L=/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin
    assert_perf 500 500 'fs.pathlist.contains L /sbin'
}
