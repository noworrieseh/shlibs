# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.tcp.helper
# import: fs.file.tmpdir

teardown() { [ -z "${H:-}" ] || net.tcp.helper.close "$H"; }

test_alive_then_gone() {
    TMPDIR=$TEST_DIR; fs.file.tmpdir h d
    net.tcp.helper.open "$d/a" H sh -c 'cat >/dev/null'
    net.tcp.helper.alive "$H"; assert_eq 0 $? "idle and running"
    net.tcp.helper.close "$H"
    net.tcp.helper.alive "$H"; assert_eq 1 $? "closed"
    H=
}
test_bad() { assert_rc 2 "net.tcp.helper.alive 'x y z'"; }

test_perf() {
    TMPDIR=$TEST_DIR; fs.file.tmpdir h d
    net.tcp.helper.open "$d/p" H sh -c 'cat >/dev/null'
    # ksh93u+'s kill builtin takes about 1.1 ms, even kill -0 (measured on macOS)
    case $TEST_SHELL in dash|bash3) _budget=1000 ;; ksh) _budget=5000 ;; *) _budget=500 ;; esac
    assert_perf "$_budget" 50 "net.tcp.helper.alive \"\$H\""
}
