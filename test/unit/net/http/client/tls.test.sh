# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# net.http.client.fetch over the shell TLS engine (-T shell, net.tls.fetch): the HTTP rules and the CA bundle
# it applies before the engine runs.  Moved from test/unit/net/tls/fetch.test.sh when net.http.client was
# deprecated; runs with test/run.sh -D.
# import: net.tls.fetch
# import: net.http.client.fetch
# import: cmd.cat
# import: data.array
. "$TEST_ROOT/test/support/certs.sh"
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

setup() {
pure_crypto && have_openssl || return 0
make_certs && tls_server PORT
}
teardown() { tls_server_stop; }

test_verified_fetch_through_http() {
only_pure || return 0
have_openssl || return 0
net.http.client.fetch -T shell -C ca.pem "https://localhost:$PORT/"; assert_eq 0 $? "$HTTP_ERROR"
assert_eq 200 "$HTTP_STATUS"
net.http.client.cleanup
}
test_http_rules_for_the_shell_engine() {
only_pure || return 0
net.http.client.fetch -T shell -k -m 5 "https://localhost:1/"; assert_eq 1 $?; assert_contains "$HTTP_ERROR" 'time limits'
# no_proxy would otherwise drop the explicit -x before the engine sees it
no_proxy= NO_PROXY=
net.http.client.fetch -T shell -k -x http://127.0.0.1:1 "https://localhost:1/"; assert_eq 1 $?; assert_contains "$HTTP_ERROR" 'proxies are not supported'
}
# no -C: the shell engine trusts net.tls.cabundle's bundle ($SSL_CERT_FILE here)
test_shell_engine_finds_a_ca_bundle() {
only_pure || return 0
have_openssl || return 0
SSL_CERT_FILE=$PWD/ca.pem net.http.client.fetch -T shell "https://localhost:$PORT/"; assert_eq 0 $? "$HTTP_ERROR"
net.http.client.cleanup
SSL_CERT_FILE=$PWD/other.pem net.http.client.fetch -T shell "https://localhost:$PORT/"; assert_eq 1 $? "a bundle without the test CA"
net.http.client.cleanup
}
