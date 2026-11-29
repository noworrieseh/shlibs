# import: ext.bsdstat.stat

test_fields_of_a_file() {
    ext.bsdstat.avail || return 0
    printf 12345 > "$TEST_DIR/f"; chmod 640 "$TEST_DIR/f"
    ext.bsdstat.stat size "$TEST_DIR/f" v; assert_eq 5 "$v"
    ext.bsdstat.stat mode "$TEST_DIR/f" v; assert_eq 640 "$v"
    ext.bsdstat.stat nlink "$TEST_DIR/f" v; assert_eq 1 "$v"
    ext.bsdstat.stat uid "$TEST_DIR/f" v; assert_eq "$(id -u)" "$v"
    ext.bsdstat.stat mtime "$TEST_DIR/f" v; assert_match "$v" '^[0-9]+$'
}

test_no_such_file_is_3_and_outvar_cleared() {
    ext.bsdstat.avail || return 0
    v=old
    ext.bsdstat.stat size "$TEST_DIR/none" v; _rc=$?
    assert_eq 3 "$_rc"; assert_eq '' "$v"
}

test_not_this_flavour_or_no_stat_is_1() {
    mkdir -p "$TEST_DIR/empty"; _p=$PATH; PATH=$TEST_DIR/empty; v=old
    ext.bsdstat.stat size x v; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"; assert_eq '' "$v"
}

test_status_2_for_a_wrong_argument_count() {
    ext.bsdstat.stat size x; assert_eq 2 $?
}

test_perf() {
    ext.bsdstat.avail || return 0
    : > "$TEST_DIR/p"
    assert_perf 12000 30 'ext.bsdstat.stat size "$TEST_DIR/p" v'
}
