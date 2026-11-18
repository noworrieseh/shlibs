# import: net.tls.fetch
# import: net.http.fetch
# import: cmd.cat
. "$TEST_ROOT/test/support/certs.sh"
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

pure_crypto() { [ "$TEST_SHELL" = bash ] || [ "$TEST_SHELL" = zsh ]; }

setup() {
pure_crypto && have_openssl || return 0
make_certs && tls_server PORT
printf 'GET / HTTP/1.0\r\nHost: localhost\r\n\r\n' >req
}
teardown() { tls_server_stop; }

test_other_shells_report_status_2() { pure_crypto && return 0; assert_rc 2 "net.tls.fetch localhost 1 localhost req resp"; }
test_insecure_fetch() {
only_pure || return 0
have_openssl || { skip_on "$TEST_SHELL" "openssl is needed for the test server" && return 0; }
net.tls.fetch localhost "$PORT" localhost req resp '' 1; assert_eq 0 $? "$TLS_ERROR"
assert_contains "$(head -1 resp)" '200 ok'
}
test_verified_fetch_through_http() {
only_pure || return 0
have_openssl || return 0
net.http.fetch -T bash -C ca.pem "https://localhost:$PORT/"; assert_eq 0 $? "$HTTP_ERROR"
assert_eq 200 "$HTTP_STATUS"
net.http.cleanup
}
test_http_rules_for_the_bash_engine() {
only_pure || return 0
net.http.fetch -T bash "https://localhost:1/"; assert_eq 1 $?; assert_contains "$HTTP_ERROR" 'needs -C'
net.http.fetch -T bash -k -m 5 "https://localhost:1/"; assert_eq 1 $?; assert_contains "$HTTP_ERROR" 'time limits'
}
test_connection_refused() { only_pure || return 0; net.tls.fetch 127.0.0.1 1 localhost req resp '' 1; assert_eq 1 $?; assert_eq 'failed to connect to 127.0.0.1:1' "$TLS_ERROR"; }

# ---- performance ------------------------------------------------------------

test_perf() {
only_pure || return 0
have_openssl || return 0
assert_perf 85000000 1 "net.tls.fetch localhost $PORT localhost req resp '' 1"   # one handshake: about 21 s
}