# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.pathlist

test_prepend() {
    L=/b:/c
    fs.pathlist.prepend L /a
    assert_eq /a:/b:/c "$L"
}

test_order_of_several() {
    L=/c
    fs.pathlist.prepend L /a /b
    assert_eq /a:/b:/c "$L"
}

test_existing_entry_is_moved() {
    L=/a:/b:/c
    fs.pathlist.prepend L /c/
    assert_eq /c/:/a:/b "$L"
}

test_unset_or_empty_gets_no_empty_entry() {
    unset L
    fs.pathlist.prepend L /a
    assert_eq /a "$L"
    L=
    fs.pathlist.prepend L /a
    assert_eq /a "$L"
}

test_export_is_kept() {
    export L=/b
    fs.pathlist.prepend L /a
    assert_eq /a:/b "$(sh -c 'printf %s "$L"')"
}

test_bad_arguments() {
    assert_rc 2 "fs.pathlist.prepend L"
    assert_rc 2 "fs.pathlist.prepend L ''"
    assert_rc 2 "fs.pathlist.prepend 'bad name' /a"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    L=/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin
    assert_perf 1000 500 'L2=$L; fs.pathlist.prepend L2 /usr/bin'
}
