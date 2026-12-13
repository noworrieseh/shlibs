# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shell.iszsh

test_iszsh() {
    case $TEST_SHELL in
        zsh) assert_ok 'shell.iszsh' ;;
        *)   assert_rc 1 'shell.iszsh' ;;
    esac
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 50 1000 'shell.iszsh'
}
