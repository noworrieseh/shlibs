# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.requests
# import: data.map
. "$TEST_ROOT/test/support/requests.sh"

setup() { net_have_python && rq_server; }
teardown() { net.http.requests.close S 2>/dev/null; rq_stop; }
g() { data.map.get r "$1" v; }
body() { net.http.requests.text r v; v=${v%"$RQ_NL"}; }

test_one_connection_for_many_requests() {
    rq_need && return 0
    net.http.requests.session S
    rq_o session S; net.http.requests.get "$(rq_u /conns)" O r; body; assert_eq 1 "$v"
    rq_o session S; net.http.requests.get "$(rq_u /chunked)" O r; body; assert_eq chunked-body "$v"
    rq_o session S data 'a=1'; net.http.requests.post "$(rq_u /echo)" O r; body; assert_contains "$v" 'body=a=1'
    rq_o session S; net.http.requests.head "$(rq_u /)" O r; g status_code; assert_eq 200 "$v"; g size; assert_eq 0 "$v"
    rq_o session S; net.http.requests.get "$(rq_u /redirect)" O r; body; assert_eq final "$v"
    rq_o session S; net.http.requests.get "$(rq_u /status/404)" O r; g status_code; assert_eq 404 "$v"
    rq_o session S; net.http.requests.get "$(rq_u /conns)" O r; body; assert_eq 1 "$v" "every request on the first connection"
}
test_without_a_session_each_call_connects() {
    rq_need && return 0
    net.http.requests.get "$(rq_u /conns)" '' r; body; assert_eq 1 "$v"
    net.http.requests.get "$(rq_u /conns)" '' r; body; assert_eq 2 "$v"
}
test_reconnects_after_connection_close() {
    rq_need && return 0
    net.http.requests.session S
    rq_o session S; net.http.requests.get "$(rq_u /ka/close)" O r; body; assert_eq 'bye
xx' "$v"
    rq_o session S; net.http.requests.get "$(rq_u /conns)" O r; assert_eq 0 $?; body; assert_eq 2 "$v"
}
test_reconnects_after_a_silent_close() {
    rq_need && return 0
    net.http.requests.session S
    rq_o session S; net.http.requests.get "$(rq_u /drop)" O r; body; assert_eq dropping "$v"
    sleep 0.2
    rq_o session S; net.http.requests.get "$(rq_u /conns)" O r; assert_eq 0 $? "the kept connection was dropped: a new one"
    body; assert_eq 2 "$v"
}
test_bodies_read_exactly() {
    rq_need && return 0
    net.http.requests.session S
    for n in 1 255 4095 4096 4097 70000; do
        python3 -c "import sys; sys.stdout.buffer.write(bytes(i % 256 for i in range($n)))" >want
        rq_o session S; net.http.requests.get "$(rq_u "/bytes?n=$n")" O r; assert_eq 0 $? "$n bytes"
        data.map.get r body v; assert_ok "cmp -s want '$v'" "$n bytes, byte for byte"
        rq_o session S; net.http.requests.get "$(rq_u "/bytes?n=$n&chunked=1")" O r; assert_eq 0 $? "$n bytes, chunked"
        data.map.get r body v; assert_ok "cmp -s want '$v'" "$n bytes chunked, byte for byte"
    done
    rq_o session S; net.http.requests.get "$(rq_u /conns)" O r; body; assert_eq 1 "$v" "all on one connection"
}
test_fifo_slots_are_reused() {
    rq_need && return 0
    net.http.requests.session S -t 5                  # a time limit: the nc helper and its FIFOs
    rq_o session S; net.http.requests.get "$(rq_u /ka/close)" O r
    rq_o session S; net.http.requests.get "$(rq_u /ka/close)" O r
    rq_o session S; net.http.requests.get "$(rq_u /conns)" O r; body; assert_eq 3 "$v" "three connections"
    set -- "$TMPDIR"/shlibs-requests.*/S.*.in
    assert_eq 1 $# "one FIFO pair, used three times: $*"
}
test_session_headers_and_override() {
    rq_need && return 0
    data.map.global HM; data.map.set HM X-Map yes
    net.http.requests.session S -H 'X-Test: session' -H HM -H 'User-Agent: agent/2'
    rq_o session S; net.http.requests.get "$(rq_u /headers)" O r; body
    assert_contains "$v" 'x-test: session'; assert_contains "$v" 'x-map: yes'; assert_contains "$v" 'user-agent: agent/2'
    rq_o session S headers 'X-Test: request' headers 'Accept:'; net.http.requests.get "$(rq_u /headers)" O r; body
    assert_contains "$v" 'x-test: request'
    case $v in *'accept: '*) fail "Accept: removed" ;; esac
    net.http.requests.session S -H 'X-Test:'          # an existing session is changed, not replaced
    rq_o session S; net.http.requests.get "$(rq_u /headers)" O r; body
    case $v in *x-test*) fail "X-Test removed from the session" ;; esac
    assert_contains "$v" 'x-map: yes'
}
test_auth_and_timeout() {
    rq_need && return 0
    net.http.requests.session S -a user:pass -t 0.5
    rq_o session S; net.http.requests.get "$(rq_u /echo)" O r; body; assert_contains "$v" 'authorization=Basic dXNlcjpwYXNz'
    rq_o session S; net.http.requests.get "$(rq_u /slow)" O r; assert_eq 1 $?
    g error_type; assert_eq Timeout "$v"
    rq_o session S timeout 5; net.http.requests.get "$(rq_u /slow)" O r; assert_eq 0 $?; body; assert_eq slow "$v"
    rq_o session S; net.http.requests.get "$(rq_u /conns)" O r; body; assert_eq 2 "$v" "a timed-out connection is not reused"
}
test_cookies_are_kept() {
    rq_need && return 0
    net.http.requests.session S -b 'pre=1'
    rq_o session S; net.http.requests.get "$(rq_u /cookie/set)" O r
    net.http.requests.cookie S sid v; assert_eq abc "$v"
    rq_o session S; net.http.requests.get "$(rq_u /echo)" O r; body
    assert_contains "$v" 'sid=abc'; assert_contains "$v" 'pre=1'
    case $v in *scoped=*|*sec=*|*bad=*) fail "a cookie for another path, https or domain was sent: $v" ;; esac
    rq_o session S; net.http.requests.get "$(rq_u /only/echo)" O r; body; assert_contains "$v" 'scoped=x'
    rq_o session S; net.http.requests.get "$(rq_u /cookie/clear)" O r
    assert_rc 1 'net.http.requests.cookie S sid'
}
test_proxy_option_and_env() {
    rq_need && return 0
    # the test server answers absolute-form requests too, so it can stand in for a proxy
    net.http.requests.session S -x "http://127.0.0.1:$RQ_PORT"
    rq_o session S; net.http.requests.get http://example.invalid/echo O r; assert_eq 0 $?
    body; assert_contains "$v" 'target=http://example.invalid/echo'
    net.http.requests.close S
    http_proxy=http://127.0.0.1:$RQ_PORT
    net.http.requests.session S
    rq_o session S; net.http.requests.get http://example.invalid/echo O r; body; assert_contains "$v" 'target=http://example.invalid/'
    net.http.requests.session S -n                  # trust_env=False
    rq_o session S; net.http.requests.get http://example.invalid/echo O r; assert_eq 1 $?
    unset http_proxy
}
# the proxy option of one request, over the session's (none here)
test_request_proxy_option() {
    rq_need && return 0
    rq_o proxy "http://127.0.0.1:$RQ_PORT"; net.http.requests.get http://example.invalid/echo O r; assert_eq 0 $?
    body; assert_contains "$v" 'target=http://example.invalid/echo'
    rq_o proxy "127.0.0.1:$RQ_PORT"; net.http.requests.get http://example.invalid/echo O r; assert_eq 0 $? 'a proxy without a scheme is http://'
}
test_session_connect_limit_and_verbose() {
    rq_need && return 0
    net.http.requests.session S -c 3 -v
    data.map.get S connect_timeout v; assert_eq 3 "$v"
    run "rq_o session S; net.http.requests.get '$(rq_u /)' O r"; assert_eq 0 "$RC"; assert_contains "$ERR" '> GET '
    net.http.requests.session S -V -c 0
    data.map.get S connect_timeout v; assert_empty "$v" "0: no limit"
    run "rq_o session S; net.http.requests.get '$(rq_u /)' O r"; assert_empty "$ERR"
}
test_bad_options() {
    assert_rc 2 'net.http.requests.session'
    assert_rc 2 "net.http.requests.session 'bad name'"
    assert_rc 2 'net.http.requests.session S -E gnutls'
    assert_rc 2 'net.http.requests.session S -M x'
    assert_rc 2 'net.http.requests.session S -Q'
    assert_rc 2 'net.http.requests.session S extra'
    assert_rc 2 'net.http.requests.session S -c x'
    assert_rc 2 "net.http.requests.session S -j ''"
    x=1; assert_rc 1 'net.http.requests.session x'
}

test_perf() {
    case $TEST_SHELL in dash|bash3) _budget=10000 ;; *) _budget=5000 ;; esac     # dash, bash 3.2: the portable map
    assert_perf "$_budget" 20 'net.http.requests.session P; net.http.requests.close P' 'a session made and closed'
}
