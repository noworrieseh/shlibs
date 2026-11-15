# import: tls.open
# import: tls.exchange
# import: tls.close
# import: cmd.cat
. "$TEST_ROOT/test/unit/tls/_helpers.sh"

teardown() { tls.close; servers_stop; }
body() { cmd.cat resp | sed '1,/^\r$/d'; }

test_other_shells_report_status_2() { pure_bash && return 0; assert_rc 2 "tls.exchange req resp"; }
test_several_requests_on_one_connection() {
    only_bash || return 0
    ka_ready || { skip_on bash "openssl and python3 are needed for the test server" && return 0; }
    tls.open 127.0.0.1 "$HTTPS_PORT" localhost '' 1; assert_eq 0 $? "$TLS_ERROR"
    rq GET /; tls.exchange req resp; assert_eq 0 $? "$TLS_ERROR"
    assert_eq 1 "$TLS_REUSABLE"; assert_eq 'hello from bashcurl tests' "$(body)"
    rq GET /chunked; tls.exchange req resp; assert_eq 1 "$TLS_REUSABLE" "chunked"
    assert_eq "$(printf '0\r\n\r\n')" "$(tail -c 5 resp)" "the response ends at the last chunk"
    rq HEAD /; tls.exchange req resp 1; assert_eq 1 "$TLS_REUSABLE" "HEAD"; assert_eq '' "$(body)"
    printf 'POST /echo HTTP/1.1\r\nHost: localhost\r\nContent-Length: 3\r\n\r\nabc' >req
    tls.exchange req resp; assert_contains "$(body)" 'body=abc'
    rq GET /conns; tls.exchange req resp; assert_eq 1 "$(body)" "all on one connection"
    rq GET /ka/close; tls.exchange req resp; assert_eq 0 $?
    assert_eq 0 "$TLS_REUSABLE" "Connection: close"; assert_eq "$(printf 'bye\nxx')" "$(body)"
}
test_no_connection() {
    only_bash || return 0
    tls.close
    : >req; tls.exchange req resp; assert_eq 1 $?; assert_eq 'no open TLS connection' "$TLS_ERROR"
}
test_bad_arguments() { assert_rc 2 'tls.exchange req'; }

# ---- performance ------------------------------------------------------------

test_perf() {
    only_bash || return 0
    ka_ready || return 0
    tls.open 127.0.0.1 "$HTTPS_PORT" localhost '' 1 || { fail "$TLS_ERROR"; return; }
    rq GET /
    assert_perf 2500000 3 'tls.exchange req resp'   # a 60-byte request, a 160-byte response: about 0.5 s
}
