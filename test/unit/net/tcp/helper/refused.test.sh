# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.tcp.helper
# import: fs.file.tmpdir

teardown() { [ -z "${H:-}" ] || net.tcp.helper.close "$H"; }

test_a_program_that_exited_with_a_failure_was_refused() {
    TMPDIR=$TEST_DIR; fs.file.tmpdir h d
    net.tcp.helper.open "$d/r" H sh -c 'exit 1'
    # open without -c keeps the connection; the supervisor records the status when the program is reaped
    net.tcp.helper.refused "$H"; assert_eq 0 $? "exit 1"
}

test_a_program_that_exited_with_0_was_not_refused() {
    TMPDIR=$TEST_DIR; fs.file.tmpdir h d
    net.tcp.helper.open "$d/z" H sh -c 'exit 0'
    net.tcp.helper.refused "$H"; assert_eq 1 $? "exit 0: the peer closed the connection"
}

test_a_program_still_running_is_not_refused() {
    TMPDIR=$TEST_DIR; fs.file.tmpdir h d
    net.tcp.helper.open "$d/a" H sh -c 'cat >/dev/null'
    net.tcp.helper.refused "$H"; assert_eq 1 $? "no status after the wait"
}

test_not_a_helper_handle_is_status_2() {
    net.tcp.helper.refused 5; assert_eq 2 $? "a numeric descriptor"
    net.tcp.helper.refused ''; assert_eq 2 $? "empty"
    net.tcp.helper.refused 'x y z'; assert_eq 2 $? "three fields only"
    net.tcp.helper.refused '5 5 0 /tmp/x'; assert_eq 2 $? "pid 0: a shell with sockets of its own"
}
