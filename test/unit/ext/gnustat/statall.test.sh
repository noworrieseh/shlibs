# import: ext.gnustat.statall

test_sixteen_words() {
    ext.gnustat.avail || return 0
    printf 12345 > "$TEST_DIR/f"; chmod 640 "$TEST_DIR/f"
    ext.gnustat.statall "$TEST_DIR/f" v; _rc=$?
    assert_eq 0 "$_rc"
    set -- $v
    assert_eq 16 "$#"
    assert_eq file "$1"; assert_eq 0640 "$2"; assert_eq 5 "$3"
}

test_l_follows_a_link() {
    ext.gnustat.avail || return 0
    : > "$TEST_DIR/t"; ln -s t "$TEST_DIR/l"
    ext.gnustat.statall "$TEST_DIR/l" a; ext.gnustat.statall -L "$TEST_DIR/l" b
    set -- $a; assert_eq link "$1"
    set -- $b; assert_eq file "$1"
}

test_no_such_file_is_3_not_this_flavour_or_no_stat_is_1() {
    ext.gnustat.avail || return 0
    v=old
    ext.gnustat.statall "$TEST_DIR/none" v; _a=$?
    mkdir -p "$TEST_DIR/empty"; _p=$PATH; PATH=$TEST_DIR/empty
    ext.gnustat.statall x v; _b=$?
    PATH=$_p
    assert_eq 31 "$_a$_b"
}

test_status_2_for_a_wrong_argument_count() {
    ext.gnustat.statall x; assert_eq 2 $?
}

test_perf() {
    ext.gnustat.avail || return 0
    : > "$TEST_DIR/p"
    assert_perf 12000 30 'ext.gnustat.statall "$TEST_DIR/p" v'
}
