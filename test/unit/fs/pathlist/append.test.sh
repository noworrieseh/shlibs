# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: fs.pathlist

test_append() {
    L=/a:/b
    fs.pathlist.append L /c
    assert_eq /a:/b:/c "$L"
}

test_order_of_several() {
    L=/a
    fs.pathlist.append L /b /c
    assert_eq /a:/b:/c "$L"
}

test_existing_entry_is_moved() {
    L=/a:/b:/c
    fs.pathlist.append L /a
    assert_eq /b:/c:/a "$L"
}

test_unset_or_empty_gets_no_empty_entry() {
    unset L
    fs.pathlist.append L /a
    assert_eq /a "$L"
    L=
    fs.pathlist.append L /a
    assert_eq /a "$L"
}

test_works_on_PATH() {
    old=$PATH
    fs.pathlist.append PATH /nonexistent/shlibs
    case $PATH in *:/nonexistent/shlibs) ;; *) fail "PATH=[$PATH]" ;; esac
    PATH=$old
}

test_bad_arguments() {
    assert_rc 2 "fs.pathlist.append L"
    assert_rc 2 "fs.pathlist.append L /a ''"
    assert_rc 2 "fs.pathlist.append 'bad name' /a"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    L=/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin
    assert_perf 1000 500 'L2=$L; fs.pathlist.append L2 /usr/bin'
}
