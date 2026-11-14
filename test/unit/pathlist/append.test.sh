# import: pathlist

test_append() {
    L=/a:/b
    pathlist.append L /c
    assert_eq /a:/b:/c "$L"
}

test_order_of_several() {
    L=/a
    pathlist.append L /b /c
    assert_eq /a:/b:/c "$L"
}

test_existing_entry_is_moved() {
    L=/a:/b:/c
    pathlist.append L /a
    assert_eq /b:/c:/a "$L"
}

test_unset_or_empty_gets_no_empty_entry() {
    unset L
    pathlist.append L /a
    assert_eq /a "$L"
    L=
    pathlist.append L /a
    assert_eq /a "$L"
}

test_works_on_PATH() {
    old=$PATH
    pathlist.append PATH /nonexistent/shlibs
    case $PATH in *:/nonexistent/shlibs) ;; *) fail "PATH=[$PATH]" ;; esac
    PATH=$old
}

test_bad_arguments() {
    assert_rc 2 "pathlist.append L"
    assert_rc 2 "pathlist.append L /a ''"
    assert_rc 2 "pathlist.append 'bad name' /a"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    L=/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin
    assert_perf 1000 500 'L2=$L; pathlist.append L2 /usr/bin'
}
