# import: ext.text.lt

test_byte_order() {
    ext.text.lt B a; assert_eq 0 $?
    ext.text.lt a B; assert_eq 1 $?
    ext.text.lt 10 9; assert_eq 0 $?
}

test_bad_arguments_are_status_2() {
    ext.text.lt a; assert_eq 2 $?
}

test_no_tool_is_status_3() {
    mkdir -p "$TEST_DIR/empty"
    _p=$PATH; PATH=$TEST_DIR/empty
    ext.text.lt a b; _rc=$?
    PATH=$_p
    assert_eq 3 "$_rc"
}

test_perf() {
    assert_perf 12000 30 'ext.text.lt a b'
}
