# import: ext.awk.lt

test_byte_order_not_number_order() {
    ext.awk.lt B a; _a=$?
    ext.awk.lt 10 9; _b=$?
    ext.awk.lt b a; _c=$?
    ext.awk.lt a a; _d=$?
    assert_eq 0 "$_a"; assert_eq 0 "$_b"; assert_eq 3 "$_c"; assert_eq 3 "$_d"
}

test_empty_and_dash_arguments() {
    ext.awk.lt '' a; _a=$?
    ext.awk.lt -- -a; _b=$?
    ext.awk.lt a ''; _c=$?
    assert_eq 0 "$_a"; assert_eq 0 "$_b"; assert_eq 3 "$_c"
}

test_numbers_are_compared_as_strings() {
    ext.awk.lt 1e2 9; _a=$?
    ext.awk.lt 0x10 2; _b=$?
    assert_eq 0 "$_a"; assert_eq 0 "$_b"
}

test_status_1_without_the_tool() {
    mkdir -p "$TEST_DIR/empty"
    _p=$PATH; PATH=$TEST_DIR/empty
    ext.awk.lt a b; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
}

test_status_2_for_the_wrong_argument_count() {
    ext.awk.lt a; _rc=$?
    assert_eq 2 "$_rc"
}

test_perf() {
    assert_perf 12000 30 'ext.awk.lt a b'
}
