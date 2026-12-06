# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: env

test_iszsh() {
    case $TEST_SHELL in
        zsh) assert_ok 'env.iszsh' ;;
        *)   assert_rc 1 'env.iszsh' ;;
    esac
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 50 1000 'env.iszsh'
}
