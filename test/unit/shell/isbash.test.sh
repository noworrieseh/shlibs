# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shell.isbash

test_isbash() {
    case $TEST_SHELL in
        bash|bash3) assert_ok 'shell.isbash' ;;
        dash)         # /bin/sh is bash in POSIX mode on macOS, dash or another shell elsewhere
                    if [ -n "${BASH_VERSION:-}" ]; then assert_ok 'shell.isbash'; else assert_rc 1 'shell.isbash'; fi ;;
        *)          assert_rc 1 'shell.isbash' ;;
    esac
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 50 1000 'shell.isbash'
}
