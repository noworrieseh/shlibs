# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: env

test_isbash() {
    case $TEST_SHELL in
        bash|bash3) assert_ok 'env.isbash' ;;
        sh)         # /bin/sh is bash in POSIX mode on macOS, dash or another shell elsewhere
                    if [ -n "${BASH_VERSION:-}" ]; then assert_ok 'env.isbash'; else assert_rc 1 'env.isbash'; fi ;;
        *)          assert_rc 1 'env.isbash' ;;
    esac
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 50 1000 'env.isbash'
}
