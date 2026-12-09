# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.tcp.helper
# import: fs.file.tmpdir
# import: io.fd.close

test_ends_the_helper() {
    TMPDIR=$TEST_DIR; fs.file.tmpdir h d
    net.tcp.helper.open "$d/c" H sh -c 'cat >/dev/null'
    read -r R W P X <<EOT
$H
EOT
    net.tcp.helper.close "$H"; assert_eq 0 $?
    assert_rc 1 "kill -0 $P 2>/dev/null" "the supervisor is gone"
}
# -d: the program gets its input's end, finishes, and the files go
test_drain_and_remove() {
    mkdir -m 700 c
    net.tcp.helper.open "$TEST_DIR/c" H sh -c 'cat >/dev/null; printf done >"$0"' "$TEST_DIR/out"
    net.tcp.helper.close -d "$H"; assert_eq 0 $?
    assert_eq done "$(cat out 2>/dev/null)" "it saw EOF and finished by itself"
    assert_rc 1 "[ -e '$TEST_DIR/c' ] || [ -e '$TEST_DIR/c.in' ] || [ -e '$TEST_DIR/c.status' ]" "removed"
}
# -d with a program that does not end at its input's end (nc on a kept-alive connection): the watchdog ends it at the
# 0.2 s bound, and nothing is left
test_drain_ends_a_program_that_does_not_finish() {
    mkdir -m 700 c
    net.tcp.helper.open "$TEST_DIR/c" H sh -c 'cat >/dev/null; exec sleep 30'
    read -r R W P X <<EOT
$H
EOT
    IFS= read -r C <"$X.child"
    net.tcp.helper.close -d "$H"; assert_eq 0 $?
    assert_rc 1 "kill -0 $C 2>/dev/null" "the program is gone"
    assert_rc 1 "kill -0 $P 2>/dev/null" "the supervisor is gone"
    assert_rc 1 "[ -e '$TEST_DIR/c' ] || [ -e '$TEST_DIR/c.drain' ]" "removed"
}
# -d from a subshell, where the supervisor is not this shell's child: it looks for the status file instead.  This
# shell closes its own copy of the write end first (the subshell closes only its copy: the program would wait for the
# end of its input until the bound)
test_drain_from_another_subshell() {
    mkdir -m 700 c
    net.tcp.helper.open "$TEST_DIR/c" H sh -c 'cat >/dev/null; printf done >"$0"' "$TEST_DIR/out"
    read -r R W P X <<EOT
$H
EOT
    io.fd.close "$W"
    ( net.tcp.helper.close -d "$H" ); assert_eq 0 $?
    assert_eq done "$(cat out 2>/dev/null)" "it saw EOF and finished by itself"
    assert_rc 1 "[ -e '$TEST_DIR/c' ] || [ -e '$TEST_DIR/c.in' ]" "removed"
}
# a caller that traps TERM: close still ends the connection (the program is killed by its pid)
test_close_when_the_caller_traps_term() {
    trap 'exit 143' TERM
    TMPDIR=$TEST_DIR; fs.file.tmpdir h d
    i=0; while [ "$i" -lt 10 ]; do
        net.tcp.helper.open "$d/t" H sh -c 'cat >/dev/null'; net.tcp.helper.close "$H"; i=$((i + 1))
    done
    read -r R W P X <<EOT
$H
EOT
    assert_rc 1 "kill -0 $P 2>/dev/null" "ended"
}
test_bad() { assert_rc 2 'net.tcp.helper.close x'; }

test_perf() {
    TMPDIR=$TEST_DIR; fs.file.tmpdir h d
    assert_perf 60000 5 "net.tcp.helper.open '$d/p' H sh -c 'cat >/dev/null'; net.tcp.helper.close \"\$H\"" 'started and ended'
    # -d: the close returns when the program ends (it waits for the supervisor), with no fixed wait; the files are
    # made again each time
    assert_perf 80000 5 "net.tcp.helper.open '$d/q' H sh -c 'cat >/dev/null'; net.tcp.helper.close -d \"\$H\"" 'started, drained, removed'
}
