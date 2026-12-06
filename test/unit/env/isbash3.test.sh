# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: env

test_isbash3() {
    case $TEST_SHELL in
        bash3) assert_ok 'env.isbash3' ;;
        sh)    # /bin/sh is bash 3.2 in POSIX mode on macOS, dash or another shell elsewhere
               case ${BASH_VERSION:-} in
                   3.*) assert_ok 'env.isbash3' ;;
                   *)   assert_rc 1 'env.isbash3' ;;
               esac ;;
        *)     assert_rc 1 'env.isbash3' ;;
    esac
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 50 1000 'env.isbash3'
}
