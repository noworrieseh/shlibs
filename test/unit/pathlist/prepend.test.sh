# import: pathlist

test_prepend() {
    L=/b:/c
    pathlist.prepend L /a
    assert_eq /a:/b:/c "$L"
}

test_order_of_several() {
    L=/c
    pathlist.prepend L /a /b
    assert_eq /a:/b:/c "$L"
}

test_existing_entry_is_moved() {
    L=/a:/b:/c
    pathlist.prepend L /c/
    assert_eq /c/:/a:/b "$L"
}

test_unset_or_empty_gets_no_empty_entry() {
    unset L
    pathlist.prepend L /a
    assert_eq /a "$L"
    L=
    pathlist.prepend L /a
    assert_eq /a "$L"
}

test_export_is_kept() {
    export L=/b
    pathlist.prepend L /a
    assert_eq /a:/b "$(sh -c 'printf %s "$L"')"
}

test_bad_arguments() {
    assert_rc 2 "pathlist.prepend L"
    assert_rc 2 "pathlist.prepend L ''"
    assert_rc 2 "pathlist.prepend 'bad name' /a"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    L=/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin
    assert_perf 1000 500 'L2=$L; pathlist.prepend L2 /usr/bin'
}
