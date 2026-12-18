# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: io.fd

test_data_waiting() {
    printf 'a\n' >f
    io.fd.open fd r f
    io.fd.ready "$fd"; rc=$?
    io.fd.close "$fd"
    case $TEST_SHELL in
        dash|bash3|ksh) assert_eq 1 "$rc" "this shell cannot tell" ;;  # ksh93: read -t 0 takes the line it finds
        *) assert_eq 0 "$rc" "a file is always ready" ;;
    esac
}
test_bad() { assert_rc 2 'io.fd.ready x'; }

test_perf() {
    : >f; io.fd.open fd r f
    assert_perf 300 100 "io.fd.ready $fd"
    io.fd.close "$fd"
}
