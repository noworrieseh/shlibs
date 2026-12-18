# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.tls.open
# import: net.tls.exchange
# import: net.tls.close
# import: cmd.cat
. "$TEST_ROOT/test/unit/net/tls/_helpers.sh"

teardown() { net.tls.close; servers_stop; }
body() { cmd.cat resp | sed '1,/^\r$/d'; }
# bodyof: the bytes of resp after its header block, in got (binary: not through sed)
bodyof() { python3 -c 'import sys; sys.stdout.buffer.write(sys.stdin.buffer.read().split(b"\r\n\r\n",1)[1])' <resp >got; }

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
# Bodies larger than one record (16 KB) go to the file as they come (IO.md 7.1): with a length, chunked
# with chunks that span records, until the connection ends, and a request body sent in several records.
test_large_bodies() {
only_pure || return 0
[ "$TEST_SHELL" = dash ] && { skip_on dash 'a 16 KB record costs seconds of data.array copies under dash'; return 0; }
ka_ready || { skip_on "$TEST_SHELL" "openssl and python3 are needed for the test server" && return 0; }
python3 -c 'import sys; sys.stdout.buffer.write(bytes(i % 251 for i in range(50000)))' >all
head -c 40000 all >want40; cp all want50
net.tls.open 127.0.0.1 "$HTTPS_PORT" localhost '' 1; assert_eq 0 $? "$TLS_ERROR"
rq GET /big; net.tls.exchange req resp; assert_eq 0 $? "$TLS_ERROR"
bodyof; assert_ok 'cmp -s want40 got' "40000 bytes with a length"
assert_eq 1 "$TLS_REUSABLE"
rq GET /big-chunked; net.tls.exchange req resp; assert_eq 0 $? "$TLS_ERROR"
assert_eq "$(printf '0\r\n\r\n')" "$(tail -c 5 resp)" "the response ends at the last chunk"
python3 -c 'import sys; d=sys.stdin.buffer.read().split(b"\r\n\r\n",1)[1]; o=b""
while True:
    l,d=d.split(b"\r\n",1); n=int(l,16)
    if n==0: break
    o+=d[:n]; d=d[n+2:]
sys.stdout.buffer.write(o)' <resp >got
assert_ok 'cmp -s want50 got' "50000 bytes in chunks of 20000 and 30000"
head -c 40000 /dev/zero | tr '\000' a >big; { printf 'POST /echo HTTP/1.1\r\nHost: localhost\r\nContent-Length: 40000\r\n\r\n'; cat big; } >req
net.tls.exchange req resp; assert_eq 0 $? "$TLS_ERROR"
assert_contains "$(body)" 'content-length=40000' "a request body in three records"
assert_contains "$(body)" "body=$(cat big)"
rq GET /big-close; net.tls.exchange req resp; assert_eq 0 $? "$TLS_ERROR"
bodyof; assert_ok 'cmp -s want40 got' "40000 bytes until the connection ends"
assert_eq 0 "$TLS_REUSABLE"
}
# a request file that cannot be read is status 1 with the reason, before a byte is sent: the connection is
# still good for the next request (__net_tls_sendfile opens it with io.fd.open)
test_unreadable_request_file() {
only_pure || return 0
ka_ready || { skip_on "$TEST_SHELL" "openssl and python3 are needed for the test server" && return 0; }
net.tls.open 127.0.0.1 "$HTTPS_PORT" localhost '' 1; assert_eq 0 $? "$TLS_ERROR"
net.tls.exchange no-such-request resp; assert_eq 1 $?
assert_eq 'cannot read no-such-request' "$TLS_ERROR"
rq GET /; net.tls.exchange req resp; assert_eq 0 $? "$TLS_ERROR"
assert_eq 'hello from bashcurl tests' "$(body)" "nothing of the bad request was sent"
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
    dash) _budget=2000000 ;;  # sh: proxy arrays and dd|od reads; about 0.5 s for one exchange
    ksh) _budget=1000000 ;; # ksh93: the POSIX client (session.ksh), about 0.2 s
esac
assert_perf "$_budget" 3 'net.tls.exchange req resp'   # a 60-byte request, a 160-byte response: about 15 ms
}