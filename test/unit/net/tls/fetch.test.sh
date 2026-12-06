# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.tls.fetch
# import: cmd.cat
# import: data.array
. "$TEST_ROOT/test/support/certs.sh"
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

setup() {
pure_crypto && have_openssl || return 0
make_certs && tls_server PORT
printf 'GET / HTTP/1.0\r\nHost: localhost\r\n\r\n' >req
}
teardown() { tls_server_stop; }

test_bad_arguments() { assert_rc 2 'net.tls.fetch localhost 1 localhost req'; }
test_insecure_fetch() {
only_pure || return 0
have_openssl || { skip_on "$TEST_SHELL" "openssl is needed for the test server" && return 0; }
net.tls.fetch localhost "$PORT" localhost req resp '' 1; assert_eq 0 $? "$TLS_ERROR"
assert_contains "$(head -1 resp)" '200 ok'
}
test_connection_refused() { only_pure || return 0; net.tls.fetch 127.0.0.1 1 localhost req resp '' 1; assert_eq 1 $?; assert_eq 'failed to connect to 127.0.0.1:1' "$TLS_ERROR"; }

# ---- performance ------------------------------------------------------------

test_perf() {
only_pure || return 0
have_openssl || return 0
assert_perf 85000000 1 "net.tls.fetch localhost $PORT localhost req resp '' 1"   # one handshake: about 21 s
}
