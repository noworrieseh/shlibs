# import: ext.cat.cat

test_writes_files_in_order_and_dash_is_stdin() {
    printf a > "$TEST_DIR/a"; printf b > "$TEST_DIR/b"
    assert_eq ab "$(ext.cat.cat "$TEST_DIR/a" "$TEST_DIR/b")"
    assert_eq in "$(printf in | ext.cat.cat -)"
}

test_x_replaces_the_subshell() {
    printf data > "$TEST_DIR/a"
    _o=$( ( ext.cat.cat -x "$TEST_DIR/a"; printf after ) )
    assert_eq data "$_o"
}

test_a_missing_file_is_3_no_cat_is_1() {
    ext.cat.cat "$TEST_DIR/none" 2>/dev/null; _a=$?
    mkdir -p "$TEST_DIR/empty"; _p=$PATH; PATH=$TEST_DIR/empty
    ext.cat.cat x; _b=$?
    ext.cat.cat -x x; _c=$?
    PATH=$_p
    assert_eq 311 "$_a$_b$_c"
}

test_status_2_for_no_file() {
    ext.cat.cat; _a=$?
    ext.cat.cat -x; _b=$?
    assert_eq 22 "$_a$_b"
}

test_perf() {
    : > "$TEST_DIR/p"
    assert_perf 12000 30 'ext.cat.cat "$TEST_DIR/p"'
}
