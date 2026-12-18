# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.procfs.ppids

setup() {
    mkdir -p "$TEST_DIR/proc/self" "$TEST_DIR/proc/1" "$TEST_DIR/proc/42" "$TEST_DIR/proc/43" "$TEST_DIR/proc/44" \
        "$TEST_DIR/proc/sys"
    printf '1 (bash) S 0 1 1 0\n' > "$TEST_DIR/proc/self/stat"
    printf '1 (init) S 0 1 1 0\n' > "$TEST_DIR/proc/1/stat"
    printf '42 (sh) S 1 42 42 0\n' > "$TEST_DIR/proc/42/stat"
    printf '43 (odd) name) (x) R 42 43 43 0\n' > "$TEST_DIR/proc/43/stat"
    : > "$TEST_DIR/proc/44/stat"
    __ext_tool_procfs_root=$TEST_DIR/proc
}
teardown() { unset __ext_tool_procfs_root; }

test_one_line_per_process_with_its_parent() {
    ext.tool.procfs.ppids _o; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq '1 0
42 1
43 42
' "$_o"
}

test_no_procfs_is_status_1() {
    __ext_tool_procfs_root=$TEST_DIR/none
    _o=stale
    ext.tool.procfs.ppids _o; _rc=$?
    assert_eq 1 "$_rc"; assert_eq '' "$_o"
}

test_the_real_proc_lists_this_shell() {
    unset __ext_tool_procfs_root
    [ -r /proc/self/stat ] || { skip_on "bash bash3 zsh dash ksh" "no /proc on this system" && return 0; }
    ext.tool.procfs.ppids _o; _rc=$?
    assert_eq 0 "$_rc"
    case "
$_o" in *"
$$ "*) ;; *) fail "this shell ($$) is not listed" ;; esac
}

test_status_2_for_the_wrong_argument_count() {
    ext.tool.procfs.ppids; _rc=$?
    assert_eq 2 "$_rc"
}

test_perf() {
    assert_perf 5000 30 'ext.tool.procfs.ppids _o'
}
