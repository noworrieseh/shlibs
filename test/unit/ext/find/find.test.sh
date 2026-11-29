# import: ext.find.find

test_lists_what_find_lists() {
    mkdir -p "$TEST_DIR/t"; : > "$TEST_DIR/t/a"
    assert_eq "$TEST_DIR/t/a" "$(ext.find.find "$TEST_DIR/t" -type f)"
}

test_a_missing_directory_is_3_no_find_is_1() {
    ext.find.find "$TEST_DIR/none" 2>/dev/null; _a=$?
    mkdir -p "$TEST_DIR/empty"; _p=$PATH; PATH=$TEST_DIR/empty
    ext.find.find . ; _b=$?
    PATH=$_p
    assert_eq 31 "$_a$_b"
}

test_status_2_for_no_argument() {
    ext.find.find; assert_eq 2 $?
}

test_perf() {
    mkdir -p "$TEST_DIR/t"
    assert_perf 12000 30 'ext.find.find "$TEST_DIR/t" -type f'
}
