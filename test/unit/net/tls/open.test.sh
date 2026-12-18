# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.tls.open
# import: net.tls.isopen
# import: net.tls.close
# import: net.tls.verify
# import: net.tls.exchange
. "$TEST_ROOT/test/unit/net/tls/_helpers.sh"

teardown() { net.tls.close; servers_stop; }

test_starts_closed() { net.tls.close; assert_fails 'net.tls.isopen'; }
test_needs_a_ca_bundle() {
only_pure || return 0
net.tls.open 127.0.0.1 1 localhost '' 0; assert_eq 1 $?; assert_contains "$TLS_ERROR" 'needs a CA bundle'
}
test_connection_refused() {
only_pure || return 0
net.tls.open 127.0.0.1 1 localhost '' 1; assert_eq 1 $?; assert_eq 'failed to connect to 127.0.0.1:1' "$TLS_ERROR"
assert_fails 'net.tls.isopen'
}
test_open() {
only_pure || return 0
ka_ready || { skip_on "$TEST_SHELL" "openssl and python3 are needed for the test server" && return 0; }
net.tls.open 127.0.0.1 "$HTTPS_PORT" localhost ca.pem 0; assert_eq 0 $? "$TLS_ERROR"
assert_ok 'net.tls.isopen'
net.tls.close; assert_fails 'net.tls.isopen'
}
test_bad_arguments() { assert_rc 2 'net.tls.open localhost 443'; }

# ---- through an HTTP proxy (the PROXY argument: a CONNECT, then the handshake inside the tunnel) -------

# the proxy is the connect target; the server name and the certificate check are still the server's
test_open_through_a_proxy() {
only_pure || return 0
ka_ready || { skip_on "$TEST_SHELL" "openssl and python3 are needed for the test server" && return 0; }
skip_if_busy "the proxy fixture closes a tunnel idle for 120 s, and net.tls.verify runs in that gap" && return 0
net_fixture connect_proxy || { fail 'no CONNECT proxy fixture'; return; }
net.tls.open 127.0.0.1 "$HTTPS_PORT" localhost ca.pem 0 "127.0.0.1:$NET_PORT"; assert_eq 0 $? "$TLS_ERROR"
assert_ok 'net.tls.isopen'
net.tls.verify; assert_eq 0 $? "the certificate is the server's, not the proxy's: $TLS_ERROR"
rq GET /; net.tls.exchange req resp; assert_eq 0 $? "$TLS_ERROR"
assert_contains "$(cat resp)" 'hello from bashcurl tests'
rq GET /conns; net.tls.exchange req resp; assert_eq 0 $?
assert_eq 1 "$(sed '1,/^\r$/d' resp)" "one connection to the server: the tunnel is kept"
assert_contains "$(head -1 "$NET_CAPTURE")" "CONNECT 127.0.0.1:$HTTPS_PORT HTTP/1.1"
}
test_a_proxy_that_refuses() {
only_pure || return 0
net_have_python || { skip_on "$TEST_SHELL" "python3 is needed for the test server" && return 0; }
net_fixture connect_refuse || { fail 'no refusing proxy fixture'; return; }
net.tls.open example.com 443 example.com '' 1 "127.0.0.1:$NET_PORT"; assert_eq 1 $?
assert_contains "$TLS_ERROR" "refused CONNECT to example.com:443"
assert_contains "$TLS_ERROR" '407'
assert_fails 'net.tls.isopen'
}
test_a_proxy_that_is_down() {
only_pure || return 0
net.tls.open example.com 443 example.com '' 1 127.0.0.1:1; assert_eq 1 $?
assert_eq 'failed to connect to proxy 127.0.0.1:1' "$TLS_ERROR"
assert_fails 'net.tls.isopen'
}

# ---- performance ------------------------------------------------------------

test_perf() {
only_pure || return 0
ka_ready || return 0
_budget=2500000
case $TEST_SHELL in
    dash) _budget=10000000 ;;  # sh: proxy arrays throughout the handshake; about 3.6 s here
esac
assert_perf "$_budget" 1 "net.tls.open 127.0.0.1 $HTTPS_PORT localhost '' 1"   # one handshake: about 0.45 s
}