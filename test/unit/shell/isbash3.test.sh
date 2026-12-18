# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shell.isbash3

test_isbash3() {
    case $TEST_SHELL in
        bash3) assert_ok 'shell.isbash3' ;;
        dash)    # /bin/sh is bash 3.2 in POSIX mode on macOS, dash or another shell elsewhere
               case ${BASH_VERSION:-} in
                   3.*) assert_ok 'shell.isbash3' ;;
                   *)   assert_rc 1 'shell.isbash3' ;;
               esac ;;
        *)     assert_rc 1 'shell.isbash3' ;;
    esac
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 50 1000 'shell.isbash3'
}
