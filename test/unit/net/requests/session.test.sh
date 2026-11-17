# import: net.requests
# import: data.map
. "$TEST_ROOT/test/support/requests.sh"

setup() { net_have_python && rq_server; }
teardown() { net.requests.close S 2>/dev/null; rq_stop; }
g() { data.map.get r "$1" v; }
body() { net.requests.text r v; v=${v%"$RQ_NL"}; }

test_one_connection_for_many_requests() {
    rq_need && return 0
    net.requests.session S
    net.requests.get -s S "$(rq_u /conns)" r; body; assert_eq 1 "$v"
    net.requests.get -s S "$(rq_u /chunked)" r; body; assert_eq chunked-body "$v"
    net.requests.post -s S -d 'a=1' "$(rq_u /echo)" r; body; assert_contains "$v" 'body=a=1'
    net.requests.head -s S "$(rq_u /)" r; g status_code; assert_eq 200 "$v"; g size; assert_eq 0 "$v"
    net.requests.get -s S "$(rq_u /redirect)" r; body; assert_eq final "$v"
    net.requests.get -s S "$(rq_u /status/404)" r; g status_code; assert_eq 404 "$v"
    net.requests.get -s S "$(rq_u /conns)" r; body; assert_eq 1 "$v" "every request on the first connection"
}
test_without_a_session_each_call_connects() {
    rq_need && return 0
    net.requests.get "$(rq_u /conns)" r; body; assert_eq 1 "$v"
    net.requests.get "$(rq_u /conns)" r; body; assert_eq 2 "$v"
}
test_reconnects_after_connection_close() {
    rq_need && return 0
    net.requests.session S
    net.requests.get -s S "$(rq_u /ka/close)" r; body; assert_eq 'bye
xx' "$v"
    net.requests.get -s S "$(rq_u /conns)" r; assert_eq 0 $?; body; assert_eq 2 "$v"
}
test_reconnects_after_a_silent_close() {
    rq_need && return 0
    net.requests.session S
    net.requests.get -s S "$(rq_u /drop)" r; body; assert_eq dropping "$v"
    sleep 0.2
    net.requests.get -s S "$(rq_u /conns)" r; assert_eq 0 $? "the kept connection was dropped: a new one"
    body; assert_eq 2 "$v"
}
test_bodies_read_exactly() {
    rq_need && return 0
    net.requests.session S
    for n in 1 255 4095 4096 4097 70000; do
        python3 -c "import sys; sys.stdout.buffer.write(bytes(i % 256 for i in range($n)))" >want
        net.requests.get -s S "$(rq_u "/bytes?n=$n")" r; assert_eq 0 $? "$n bytes"
        data.map.get r body v; assert_ok "cmp -s want '$v'" "$n bytes, byte for byte"
        net.requests.get -s S "$(rq_u "/bytes?n=$n&chunked=1")" r; assert_eq 0 $? "$n bytes, chunked"
        data.map.get r body v; assert_ok "cmp -s want '$v'" "$n bytes chunked, byte for byte"
    done
    net.requests.get -s S "$(rq_u /conns)" r; body; assert_eq 1 "$v" "all on one connection"
}
test_fifo_slots_are_reused() {
    rq_need && return 0
    net.requests.session S -t 5                  # a time limit: the nc helper and its FIFOs
    net.requests.get -s S "$(rq_u /ka/close)" r
    net.requests.get -s S "$(rq_u /ka/close)" r
    net.requests.get -s S "$(rq_u /conns)" r; body; assert_eq 3 "$v" "three connections"
    set -- "$TMPDIR"/shlibs-requests.*/S.*.in
    assert_eq 1 $# "one FIFO pair, used three times: $*"
}
test_session_headers_and_override() {
    rq_need && return 0
    data.map.global HM; data.map.set HM X-Map yes
    net.requests.session S -H 'X-Test: session' -H HM -H 'User-Agent: agent/2'
    net.requests.get -s S "$(rq_u /headers)" r; body
    assert_contains "$v" 'x-test: session'; assert_contains "$v" 'x-map: yes'; assert_contains "$v" 'user-agent: agent/2'
    net.requests.get -s S -H 'X-Test: request' -H 'Accept:' "$(rq_u /headers)" r; body
    assert_contains "$v" 'x-test: request'
    case $v in *'accept: '*) fail "Accept: removed" ;; esac
    net.requests.session S -H 'X-Test:'          # an existing session is changed, not replaced
    net.requests.get -s S "$(rq_u /headers)" r; body
    case $v in *x-test*) fail "X-Test removed from the session" ;; esac
    assert_contains "$v" 'x-map: yes'
}
test_auth_and_timeout() {
    rq_need && return 0
    net.requests.session S -a user:pass -t 0.5
    net.requests.get -s S "$(rq_u /echo)" r; body; assert_contains "$v" 'authorization=Basic dXNlcjpwYXNz'
    net.requests.get -s S "$(rq_u /slow)" r; assert_eq 1 $?
    g error_type; assert_eq Timeout "$v"
    net.requests.get -s S -t 5 "$(rq_u /slow)" r; assert_eq 0 $?; body; assert_eq slow "$v"
    net.requests.get -s S "$(rq_u /conns)" r; body; assert_eq 2 "$v" "a timed-out connection is not reused"
}
test_cookies_are_kept() {
    rq_need && return 0
    net.requests.session S -b 'pre=1'
    net.requests.get -s S "$(rq_u /cookie/set)" r
    net.requests.cookie S sid v; assert_eq abc "$v"
    net.requests.get -s S "$(rq_u /echo)" r; body
    assert_contains "$v" 'sid=abc'; assert_contains "$v" 'pre=1'
    case $v in *scoped=*|*sec=*|*bad=*) fail "a cookie for another path, https or domain was sent: $v" ;; esac
    net.requests.get -s S "$(rq_u /only/echo)" r; body; assert_contains "$v" 'scoped=x'
    net.requests.get -s S "$(rq_u /cookie/clear)" r
    assert_rc 1 'net.requests.cookie S sid'
}
test_proxy_option_and_env() {
    rq_need && return 0
    # the test server answers absolute-form requests too, so it can stand in for a proxy
    net.requests.session S -x "http://127.0.0.1:$RQ_PORT"
    net.requests.get -s S http://example.invalid/echo r; assert_eq 0 $?
    body; assert_contains "$v" 'target=http://example.invalid/echo'
    net.requests.close S
    http_proxy=http://127.0.0.1:$RQ_PORT
    net.requests.session S
    net.requests.get -s S http://example.invalid/echo r; body; assert_contains "$v" 'target=http://example.invalid/'
    net.requests.session S -n                  # trust_env=False
    net.requests.get -s S http://example.invalid/echo r; assert_eq 1 $?
    unset http_proxy
}
test_bad_options() {
    assert_rc 2 'net.requests.session'
    assert_rc 2 "net.requests.session 'bad name'"
    assert_rc 2 'net.requests.session S -E gnutls'
    assert_rc 2 'net.requests.session S -M x'
    assert_rc 2 'net.requests.session S -Q'
    assert_rc 2 'net.requests.session S extra'
    x=1; assert_rc 1 'net.requests.session x'
}

test_perf() {
    case $TEST_SHELL in sh|bash3) _budget=10000 ;; *) _budget=5000 ;; esac     # sh, bash 3.2: the portable map
    assert_perf "$_budget" 20 'net.requests.session P; net.requests.close P' 'a session made and closed'
}
