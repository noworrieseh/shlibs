# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.procfs.state

setup() {
    mkdir -p "$TEST_DIR/proc/self" "$TEST_DIR/proc/42" "$TEST_DIR/proc/43" "$TEST_DIR/proc/44" "$TEST_DIR/proc/45"
    printf '1 (bash) S 0 1 1 0\n' > "$TEST_DIR/proc/self/stat"
    printf '42 (sleep) Z 1 42 42 0 -1\n' > "$TEST_DIR/proc/42/stat"
    printf '43 (odd) name) (x) R 1 43 43 0 -1\n' > "$TEST_DIR/proc/43/stat"
    : > "$TEST_DIR/proc/44/stat"
    printf 'garbage\n' > "$TEST_DIR/proc/45/stat"
    __ext_tool_procfs_root=$TEST_DIR/proc
}
teardown() { unset __ext_tool_procfs_root; }

test_the_letter_after_the_command_name() {
    ext.tool.procfs.state 42 _o; _rc=$?
    assert_eq 0 "$_rc"; assert_eq Z "$_o"
}

test_a_name_with_parentheses_and_spaces_is_skipped_whole() {
    ext.tool.procfs.state 43 _o
    assert_eq R "$_o"
}

test_no_such_process_is_status_3_and_clears_outvar() {
    _o=stale
    ext.tool.procfs.state 99 _o; _rc=$?
    assert_eq 3 "$_rc"; assert_eq '' "$_o"
}

test_an_empty_file_is_status_3() {
    ext.tool.procfs.state 44 _o; _rc=$?
    assert_eq 3 "$_rc"
}

test_a_file_that_is_not_a_stat_line_is_status_1() {
    _o=stale
    ext.tool.procfs.state 45 _o; _rc=$?
    assert_eq 1 "$_rc"; assert_eq '' "$_o"
}

test_no_procfs_is_status_1() {
    __ext_tool_procfs_root=$TEST_DIR/none
    _o=stale
    ext.tool.procfs.state 42 _o; _rc=$?
    assert_eq 1 "$_rc"; assert_eq '' "$_o"
}

test_the_real_proc_where_there_is_one() {
    unset __ext_tool_procfs_root
    [ -r /proc/self/stat ] || { skip_on "bash bash3 zsh dash ksh" "no /proc on this system" && return 0; }
    ext.tool.procfs.state "$$" _o; _rc=$?
    assert_eq 0 "$_rc"
    case $_o in [RSD]) ;; *) fail "this shell's state is $_o" ;; esac
}

test_status_2_for_the_wrong_argument_count() {
    ext.tool.procfs.state 42; _rc=$?
    assert_eq 2 "$_rc"
}

test_perf() {
    assert_perf 3000 30 'ext.tool.procfs.state 42 _o'
}
