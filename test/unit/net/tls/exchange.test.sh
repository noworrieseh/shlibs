# import: net.tls.open
# import: net.tls.exchange
# import: net.tls.close
# import: cmd.cat
. "$TEST_ROOT/test/unit/net/tls/_helpers.sh"

teardown() { net.tls.close; servers_stop; }
body() { cmd.cat resp | sed '1,/^\r$/d'; }

test_no_connection() {
    only_pure || return 0
    net.tls.close
    : >req; net.tls.exchange req resp; assert_eq 1 $?; assert_eq 'no open TLS connection' "$TLS_ERROR"
}
test_several_requests_on_one_connection() {
only_pure || return 0
ka_ready || { skip_on "$TEST_SHELL" "openssl and python3 are needed for the test server" && return 0; }
net.tls.open 127.0.0.1 "$HTTPS_PORT" localhost '' 1; assert_eq 0 $? "$TLS_ERROR"
rq GET /; net.tls.exchange req resp; assert_eq 0 $? "$TLS_ERROR"
assert_eq 1 "$TLS_REUSABLE"; assert_eq 'hello from bashcurl tests' "$(body)"
rq GET /chunked; net.tls.exchange req resp; assert_eq 1 "$TLS_REUSABLE" "chunked"
assert_eq "$(printf '0\r\n\r\n')" "$(tail -c 5 resp)" "the response ends at the last chunk"
rq HEAD /; net.tls.exchange req resp 1; assert_eq 1 "$TLS_REUSABLE" "HEAD"; assert_eq '' "$(body)"
printf 'POST /echo HTTP/1.1\r\nHost: localhost\r\nContent-Length: 3\r\n\r\nabc' >req
net.tls.exchange req resp; assert_contains "$(body)" 'body=abc'
rq GET /conns; net.tls.exchange req resp; assert_eq 1 "$(body)" "all on one connection"
rq GET /ka/close; net.tls.exchange req resp; assert_eq 0 $?
assert_eq 0 "$TLS_REUSABLE" "Connection: close"; assert_eq "$(printf 'bye\nxx')" "$(body)"
}
test_no_connection() {
only_pure || return 0
net.tls.close
: >req; net.tls.exchange req resp; assert_eq 1 $?; assert_eq 'no open TLS connection' "$TLS_ERROR"
}
test_bad_arguments() { assert_rc 2 'net.tls.exchange req'; }

# ---- performance ------------------------------------------------------------

test_perf() {
only_pure || return 0
ka_ready || return 0
net.tls.open 127.0.0.1 "$HTTPS_PORT" localhost '' 1 || { fail "$TLS_ERROR"; return; }
rq GET /
_budget=100000
case $TEST_SHELL in
    sh) _budget=2000000 ;;  # sh: proxy arrays and dd|od reads; about 0.5 s for one exchange
esac
assert_perf "$_budget" 3 'net.tls.exchange req resp'   # a 60-byte request, a 160-byte response: about 15 ms
}