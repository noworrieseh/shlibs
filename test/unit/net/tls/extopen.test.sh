# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.tls.extopen
# import: net.tcp.helper
# import: net.tcp.write
# import: fs.file.tmpdir
. "$TEST_ROOT/test/support/certs.sh"
. "$TEST_ROOT/test/support/net.sh"

teardown() { [ -z "${H:-}" ] || net.tcp.helper.close "$H"; servers_stop; }
need() { have_openssl && net_have_python && make_certs && https_server leaf.pem leaf.key && return 1; skip_on "$TEST_SHELL" "openssl and python3 are needed"; return 0; }
req() { printf 'GET %s HTTP/1.1\r\nHost: localhost\r\nConnection: keep-alive\r\n\r\n' "$1" >req; }

test_kept_connection() {
    need && return 0
    TMPDIR=$TEST_DIR; fs.file.tmpdir o d
    net.tls.extopen -C ca.pem localhost "$HTTPS_PORT" "$d/s" H; assert_eq 0 $?
    read -r R W P X <<EOT
$H
EOT
    req /conns; net.tcp.write "$W" '' req
    IFS= read -r l <&"$R"; assert_contains "$l" 'HTTP/1.1 200'
}
test_bad_certificate_gives_nothing() {
    need && return 0
    TMPDIR=$TEST_DIR; fs.file.tmpdir o d
    net.tls.extopen -C other.pem localhost "$HTTPS_PORT" "$d/s" H
    read -r R W P X <<EOT
$H
EOT
    req /; net.tcp.write "$W" '' req
    l=; IFS= read -r l <&"$R"
    assert_eq '' "$l" "no response"
    assert_contains "$(cat "$d/s.err")" 'verif'
}
test_bad() { assert_rc 2 'net.tls.extopen h 1 p'; assert_rc 2 'net.tls.extopen -q h 1 p H'; }

test_perf() {
    command -v openssl >/dev/null 2>&1 || return 0
    TMPDIR=$TEST_DIR; fs.file.tmpdir o d
    assert_perf 80000 3 "net.tls.extopen -k 127.0.0.1 1 '$d/p' H; net.tcp.helper.close \"\$H\"" 'a helper started and ended'
    H=
}
