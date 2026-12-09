# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: ext.tool.ps.ppids

test_this_shell_is_listed_with_its_parent() {
    ext.tool.ps.ppids _o; _rc=$?
    assert_eq 0 "$_rc"
    _found=
    while read -r _p _q; do
        [ "$_p" = "$$" ] || continue
        _found=$_q
    done <<EOF
$_o
EOF
    assert_eq "$PPID" "$_found"
}

test_status_1_when_missing() {
    mkdir -p "$TEST_DIR/empty"
    _p=$PATH; PATH=$TEST_DIR/empty; _o=old
    ext.tool.ps.ppids _o; _rc=$?
    PATH=$_p
    assert_eq 1 "$_rc"; assert_eq '' "$_o"
}

test_status_2_for_the_wrong_argument_count() {
    ext.tool.ps.ppids; assert_eq 2 $?
}

test_perf() {
    # ps -A: about 11 ms on macOS with 650 processes
    assert_perf 50000 20 'ext.tool.ps.ppids _o'
}
