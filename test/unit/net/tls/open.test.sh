# import: net.tls.open
# import: net.tls.isopen
# import: net.tls.close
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

# ---- performance ------------------------------------------------------------

test_perf() {
only_pure || return 0
ka_ready || return 0
_budget=2500000
case $TEST_SHELL in
    sh) _budget=10000000 ;;  # sh: proxy arrays throughout the handshake; about 3.6 s here
esac
assert_perf "$_budget" 1 "net.tls.open 127.0.0.1 $HTTPS_PORT localhost '' 1"   # one handshake: about 0.45 s
}