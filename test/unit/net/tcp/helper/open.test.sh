# import: net.tcp.helper
# import: net.tcp.write
# import: fs.file.tmpdir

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
# -c: a program that fails at once is a failed open; one that runs, or exits 0, is a connection
test_connect_check() {
    TMPDIR=$TEST_DIR; fs.file.tmpdir h d
    assert_rc 1 "net.tcp.helper.open -c '$d/f' H sh -c 'exit 1'" "refused"
    net.tcp.helper.open -c "$d/f" H sh -c 'printf "bye\n"'; assert_eq 0 $? "closed at once: still a connection"
    read -r R W P X <<EOT
$H
EOT
    IFS= read -r l <&"$R"; assert_eq bye "$l" "its data is still there"
    net.tcp.helper.close "$H"
    net.tcp.helper.open -c "$d/f" H sh -c 'cat >/dev/null'; assert_eq 0 $? "running"
    assert_ok "[ -s '$d/f.child' ]" "the supervisor wrote the program's pid"
}
test_bad() { assert_rc 2 'net.tcp.helper.open p'; assert_rc 2 "net.tcp.helper.open p 'bad name' true"; }

test_perf() {
    echoer; TMPDIR=$TEST_DIR; fs.file.tmpdir h d
    net.tcp.helper.open "$d/p" H sh "$TEST_DIR/echoer.sh"; net.tcp.helper.close "$H"; H=
    assert_perf 60000 5 "net.tcp.helper.open '$d/p' H sh '$TEST_DIR/echoer.sh'; net.tcp.helper.close \"\$H\"" 'a helper started and ended'
}
