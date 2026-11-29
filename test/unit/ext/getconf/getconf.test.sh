# import: ext.getconf.getconf

test_matches_getconf() {
    ext.getconf.getconf PAGE_SIZE v; _rc=$?
    assert_eq 0 "$_rc"; assert_eq "$(getconf PAGE_SIZE)" "$v"
}

test_status_1_for_an_unknown_name_and_outvar_cleared() {
    v=old
    ext.getconf.getconf NO_SUCH_NAME_XYZ v 2>/dev/null; _rc=$?
    assert_eq 1 "$_rc"; assert_eq '' "$v"
}

test_status_2_for_a_wrong_argument_count() {
    ext.getconf.getconf PAGE_SIZE; _a=$?
    assert_eq 2 "$_a"
}

test_perf() {
    assert_perf 12000 30 'ext.getconf.getconf PAGE_SIZE t'
}
