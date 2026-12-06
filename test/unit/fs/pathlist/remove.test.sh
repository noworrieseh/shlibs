# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.pathlist

test_removes_every_copy() {
    L=/a:/b:/a:/c
    fs.pathlist.remove L /a
    assert_eq /b:/c "$L"
}

test_several_dirs_and_trailing_slashes() {
    L=/a/:/b:/c//:/d
    fs.pathlist.remove L /a /c/
    assert_eq /b:/d "$L"
}

test_empty_entries_are_kept_unless_asked() {
    L=/a::/b
    fs.pathlist.remove L /a
    assert_eq :/b "$L"
    fs.pathlist.remove L ''
    assert_eq /b "$L"
}

test_glob_characters_are_literal() {
    L='/a*:/ab:/[x]'
    fs.pathlist.remove L '/a*' '/[x]'
    assert_eq /ab "$L"
}

test_status() {
    L=/a:/b
    assert_rc 1 "fs.pathlist.remove L /z"
    assert_eq /a:/b "$L"
    unset U
    assert_rc 1 "fs.pathlist.remove U /a"
    assert_eq unset "${U-unset}"
    assert_rc 2 "fs.pathlist.remove 'bad name' /a"
}

test_no_globals_left() {
    L=/a:/b; fs.pathlist.remove L /a
    assert_eq "" "${__pl_var-}${__pl_in-}${__pl_set-}${__pl_out-}${__pl_rc-}"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    L=/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin
    assert_perf 1000 500 'L2=$L; fs.pathlist.remove L2 /usr/bin'
}
