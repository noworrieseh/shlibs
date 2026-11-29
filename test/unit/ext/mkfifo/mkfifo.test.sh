# import: ext.mkfifo.mkfifo

test_makes_a_fifo_and_an_existing_one_is_3() {
    ext.mkfifo.mkfifo "$TEST_DIR/f"; _a=$?
    ext.mkfifo.mkfifo "$TEST_DIR/f" 2>/dev/null; _b=$?
    assert_eq 03 "$_a$_b"
    [ -p "$TEST_DIR/f" ] || fail "not a fifo"
}

test_no_mkfifo_is_1() {
    mkdir -p "$TEST_DIR/empty"; _p=$PATH; PATH=$TEST_DIR/empty
    ext.mkfifo.mkfifo x; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
}

test_status_2_for_no_path() {
    ext.mkfifo.mkfifo; assert_eq 2 $?
}

test_perf() {
    assert_perf 12000 30 'rm -f "$TEST_DIR/pf"; ext.mkfifo.mkfifo "$TEST_DIR/pf"'
}
