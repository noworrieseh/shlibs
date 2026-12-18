# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: env.issh

test_issh() {
    case $TEST_SHELL in
        dash) assert_ok "env.issh" ;;
        *)  assert_fails "env.issh" ;;
    esac
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 50 1000 'env.issh'
}
