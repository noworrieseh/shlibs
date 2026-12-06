# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.procfs.comm

setup() {
    mkdir -p "$TEST_DIR/proc/self" "$TEST_DIR/proc/42" "$TEST_DIR/proc/43" "$TEST_DIR/proc/44"
    printf 'bash\n' > "$TEST_DIR/proc/self/comm"
    printf 'sshd\n' > "$TEST_DIR/proc/42/comm"
    printf -- '-zsh\n' > "$TEST_DIR/proc/43/comm"
    : > "$TEST_DIR/proc/44/comm"
    __ext_tool_procfs_root=$TEST_DIR/proc
}
teardown() { unset __ext_tool_procfs_root; }

test_the_name_in_the_file() {
    ext.tool.procfs.comm 42 _o; _rc=$?
    assert_eq 0 "$_rc"; assert_eq sshd "$_o"
}

test_the_hyphen_of_a_login_shell_is_dropped() {
    ext.tool.procfs.comm 43 _o
    assert_eq zsh "$_o"
}

test_no_such_process_is_status_3_and_clears_outvar() {
    _o=stale
    ext.tool.procfs.comm 99 _o; _rc=$?
    assert_eq 3 "$_rc"; assert_eq '' "$_o"
}

test_an_empty_file_is_status_3() {
    ext.tool.procfs.comm 44 _o; _rc=$?
    assert_eq 3 "$_rc"
}

test_no_procfs_is_status_1() {
    __ext_tool_procfs_root=$TEST_DIR/none
    _o=stale
    ext.tool.procfs.comm 42 _o; _rc=$?
    assert_eq 1 "$_rc"; assert_eq '' "$_o"
}

test_status_2_for_the_wrong_argument_count() {
    ext.tool.procfs.comm 42; _rc=$?
    assert_eq 2 "$_rc"
}

test_perf() {
    assert_perf 3000 30 'ext.tool.procfs.comm 42 _o'
}
