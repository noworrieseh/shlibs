# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.readlink.readlink

test_where_a_link_points_and_with_f_the_full_path() {
    mkdir -p "$TEST_DIR/d"; : > "$TEST_DIR/d/t"; ln -s t "$TEST_DIR/d/l"
    ext.tool.readlink.readlink "$TEST_DIR/d/l" v; assert_eq t "$v"
    ext.tool.readlink.readlink -f "$TEST_DIR/d/l" v
    case $v in */d/t) ;; *) fail "got $v" ;; esac
}

test_not_a_link_is_3_and_outvar_cleared_no_readlink_is_1() {
    : > "$TEST_DIR/f"; v=old
    ext.tool.readlink.readlink "$TEST_DIR/f" v; _a=$?
    mkdir -p "$TEST_DIR/empty"; _p=$PATH; PATH=$TEST_DIR/empty; v=old
    ext.tool.readlink.readlink x v; _b=$?
    PATH=$_p
    assert_eq 31 "$_a$_b"; assert_eq '' "$v"
}

test_status_2_for_a_wrong_argument_count() {
    ext.tool.readlink.readlink x; assert_eq 2 $?
}

test_perf() {
    mkdir -p "$TEST_DIR/d"; ln -sf t "$TEST_DIR/d/l"
    assert_perf 12000 30 'ext.tool.readlink.readlink "$TEST_DIR/d/l" v'
}
