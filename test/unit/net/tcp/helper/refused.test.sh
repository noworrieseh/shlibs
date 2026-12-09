# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.tcp.helper
# import: fs.file.tmpdir
# import: proc.until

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

# The usual case: the question comes while the program is exiting.  Once it is gone the answer is the supervisor's
# status (proc.wait), and PREFIX.waited marks the supervisor as waited for: alive says 1, close leaves its pid alone and
# does not hang.  Whether the status file was already there when asked (no wait, no marker) depends on timing, so 20
# tries count both (noted); either way the answer is right.
test_the_supervisor_waited_for_is_left_alone() {
    TMPDIR=$TEST_DIR; fs.file.tmpdir h d
    _i=0 _w=0 _s=0
    while [ "$_i" -lt 20 ]; do
        net.tcp.helper.open "$d/w" H sh -c 'exit 3'
        read -r R W P X <<EOT
$H
EOT
        net.tcp.helper.refused "$H"; assert_eq 0 $? "exit 3 ($_i)"
        if [ -f "$X.waited" ]; then
            _w=$((_w + 1))
            assert_rc 1 "net.tcp.helper.alive '$H'" "waited for: not alive ($_i)"
        else
            _s=$((_s + 1))
        fi
        net.tcp.helper.close "$H"; H=
        _i=$((_i + 1))
    done
    net.tcp.helper.open "$d/w" H sh -c 'cat >/dev/null'
    assert_rc 1 "[ -e '$d/w.waited' ]" "a new open with the same PREFIX starts without the mark"
    note "waited for the supervisor: $_w; the status was there already: $_s"
}

# The path the wait is for, made certain: the program is gone and the status not (yet) there.  The test lets the
# supervisor write the file (proc.until: a file another process writes), then removes it; the supervisor has exited but
# is not waited for, so the question waits for it and takes its status.
test_a_gone_program_without_a_status_file_is_answered_by_the_supervisor() {
    TMPDIR=$TEST_DIR; fs.file.tmpdir h d
    net.tcp.helper.open "$d/g" H sh -c 'exit 3'
    proc.until [ -f "$d/g.status" ] || { fail 'no status'; return; }
    rm -f "$d/g.status"
    net.tcp.helper.refused "$H"; assert_eq 0 $? "exit 3, told by the supervisor"
    assert_ok "[ -f '$d/g.waited' ]" "marked as waited for"
    assert_rc 1 "net.tcp.helper.alive '$H'" "not alive"
    net.tcp.helper.close "$H"; assert_eq 0 $? "close leaves the waited-for pid alone"
    H=
}

# From a subshell the supervisor is not this shell's child: it looks for the status file, as before
test_from_another_subshell() {
    TMPDIR=$TEST_DIR; fs.file.tmpdir h d
    net.tcp.helper.open "$d/s" H sh -c 'exit 1'
    ( net.tcp.helper.refused "$H" ); assert_eq 0 $? "exit 1"
    read -r R W P X <<EOT
$H
EOT
    assert_rc 1 "[ -e '$d/s.waited' ]" "not waited for here: no mark"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    TMPDIR=$TEST_DIR; fs.file.tmpdir h d
    # a refused helper: open, the question, close (the question waits for the program to exit, then for the status)
    assert_perf 60000 5 "net.tcp.helper.open '$d/p' H sh -c 'exit 1'; net.tcp.helper.refused \"\$H\"; net.tcp.helper.close \"\$H\"; H=" 'refused'
}
