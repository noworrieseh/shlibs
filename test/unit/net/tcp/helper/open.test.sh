# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.tcp.helper
# import: net.tcp.write
# import: fs.file.tmpdir
# import: io.fd.close

teardown() { [ -z "${H:-}" ] || net.tcp.helper.close "$H"; }
# a helper that answers each line it reads with "got LINE" (sh, like the connect programs)
echoer() { printf '%s\n' 'while IFS= read -r l; do printf "got %s\n" "$l"; done' >echoer.sh; }

test_a_conversation() {
    echoer; TMPDIR=$TEST_DIR; fs.file.tmpdir h d
    net.tcp.helper.open "$d/c.0" H sh "$TEST_DIR/echoer.sh"; assert_eq 0 $?
    read -r R W P X <<EOT
$H
EOT
    net.tcp.write "$W" 'one
'
    IFS= read -r l <&"$R"; assert_eq 'got one' "$l"
    net.tcp.write "$W" 'two
'
    IFS= read -r l <&"$R"; assert_eq 'got two' "$l" "the same connection"
    assert_ok "[ -p '$d/c.0.in' ] && [ -p '$d/c.0.out' ]"
}
test_fifos_are_reused() {
    echoer; TMPDIR=$TEST_DIR; fs.file.tmpdir h d
    net.tcp.helper.open "$d/c.0" H sh "$TEST_DIR/echoer.sh"; net.tcp.helper.close "$H"
    net.tcp.helper.open "$d/c.0" H sh "$TEST_DIR/echoer.sh"; assert_eq 0 $? "the same slot again"
    read -r R W P X <<EOT
$H
EOT
    net.tcp.write "$W" 'x
'
    IFS= read -r l <&"$R"; assert_eq 'got x' "$l"
}
# -c: a program that has failed once both FIFOs are open is a failed open; one that runs, or exits 0, is a
# connection.  There is no delay, so a program that fails just after the opens is a connection whose refusal
# net.tcp.helper.refused tells: either is right (noted over 20 tries).  The opens return before the program
# has run, so in practice every refusal is told after the open (2026-12-09: 20 of 20 in each shell).
test_connect_check() {
    TMPDIR=$TEST_DIR; fs.file.tmpdir h d
    _i=0 _early=0 _late=0
    while [ "$_i" -lt 20 ]; do
        net.tcp.helper.open -c "$d/f" H sh -c 'exit 1'; _rc=$?
        if [ "$_rc" = 0 ]; then
            net.tcp.helper.refused "$H"; assert_eq 0 $? "refused, told after the open ($_i)"
            net.tcp.helper.close "$H"
            _late=$((_late + 1))
        else
            assert_eq 1 "$_rc" "refused ($_i)"
            _early=$((_early + 1))
        fi
        _i=$((_i + 1))
    done
    note "refused: $_early at the open, $_late after it"
    net.tcp.helper.open -c "$d/f" H sh -c 'printf "bye\n"'; assert_eq 0 $? "closed at once: still a connection"
    read -r R W P X <<EOT
$H
EOT
    IFS= read -r l <&"$R"; assert_eq bye "$l" "its data is still there"
    net.tcp.helper.close "$H"
    net.tcp.helper.open -c "$d/f" H sh -c 'cat >/dev/null'; assert_eq 0 $? "running"
    assert_ok "[ -s '$d/f.child' ]" "the supervisor wrote the program's pid"
}
# a second helper holds none of the first one's descriptors: closing the first connection's write end
# ends its program's input at once, though the second is still running (it used to inherit that write
# end, and the first program waited for an end of input that never came)
test_a_later_helper_does_not_hold_an_earlier_connection() {
    TMPDIR=$TEST_DIR; fs.file.tmpdir h d
    net.tcp.helper.open "$d/a" HA cat || { fail 'no first helper'; return; }
    net.tcp.helper.open "$d/b" H cat || { fail 'no second helper'; return; }
    read -r RA WA PA XA <<EOT
$HA
EOT
    io.fd.close "$WA"
    i=0; while [ "$i" -lt 40 ] && [ ! -f "$d/a.status" ]; do sleep 0.05; i=$((i + 1)); done
    assert_ok "[ -f '$d/a.status' ]" "the first program saw the end of its input"
    io.fd.close "$RA" 2>/dev/null
    wait "$PA" 2>/dev/null
}
test_bad() { assert_rc 2 'net.tcp.helper.open p'; assert_rc 2 "net.tcp.helper.open p 'bad name' true"; }

test_perf() {
    echoer; TMPDIR=$TEST_DIR; fs.file.tmpdir h d
    net.tcp.helper.open "$d/p" H sh "$TEST_DIR/echoer.sh"; net.tcp.helper.close "$H"; H=
    assert_perf 60000 5 "net.tcp.helper.open '$d/p' H sh '$TEST_DIR/echoer.sh'; net.tcp.helper.close \"\$H\"" 'a helper started and ended'
}
