# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.sh.supervise

test_status_1_without_exec_when_sh_is_missing() {
    mkdir -p "$TEST_DIR/empty"
    _p=$PATH; PATH=$TEST_DIR/empty
    ext.tool.sh.supervise "$TEST_DIR/p" 1 true; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"
}

test_status_2_for_too_few_arguments() {
    ext.tool.sh.supervise a 1; assert_eq 2 $?
}
