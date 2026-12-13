# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shell.name

test_shell() {
    # the bash3 test shell (bash 3.2) loads the .bash files too: its file-selection name is bash
    case $TEST_SHELL in bash3) _want=bash ;; *) _want=$TEST_SHELL ;; esac
    shell.name r
    assert_eq "$_want" "$r"
    assert_out "$_want" "shell.name"
    assert_rc 2 "shell.name 'bad name'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 100 1000 'shell.name r'
}
