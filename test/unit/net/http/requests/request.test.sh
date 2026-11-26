# import: net.http.requests
# import: data.map
# import: json
# import: data.array
. "$TEST_ROOT/test/support/requests.sh"
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

setup() { net_have_python && rq_server; }
teardown() { net.http.requests.close S 2>/dev/null; rq_stop; }
g() { data.map.get r "$1" v; }
body() { net.http.requests.text r v; v=${v%"$RQ_NL"}; }
need_https() { have_openssl && net_have_python && rq_https_server && return 1; skip_on "$TEST_SHELL" "openssl and python3 are needed"; return 0; }

test_any_method() {
    rq_need && return 0
    net.http.requests.request put -d x "$(rq_u /echo)" r; assert_eq 0 $?
    body; assert_contains "$v" method=PUT; assert_contains "$v" body=x
    g request_method; assert_eq PUT "$v"
}
test_json_and_form_bodies() {
    rq_need && return 0
    net.http.requests.request POST -j '{"a": 1}' "$(rq_u /echo)" r; body
    assert_contains "$v" 'body={"a": 1}'; assert_contains "$v" 'content-type=application/json'
    json.parse J '{"name":"x y","list":[1,true]}'
    net.http.requests.request POST -j J "$(rq_u /echo)" r; body
    assert_contains "$v" 'body={"name":"x y","list":[1,true]}' "a json document is sent as compact JSON"
    json.get J .list R
    net.http.requests.request POST -j R "$(rq_u /echo)" r; body
    assert_contains "$v" 'body=[1,true]' "a reference: its value"
    json.free R; json.free J
    data.map.global F; data.map.set F name 'A B'; data.map.set F x '&'
    net.http.requests.request POST -d F "$(rq_u /echo)" r; body
    assert_contains "$v" 'content-type=application/x-www-form-urlencoded'
    assert_contains "$v" 'name=A%20B'; assert_contains "$v" 'x=%26'
    printf 'from\nfile' >data
    net.http.requests.request POST -f data -H 'Content-Type: text/plain' "$(rq_u /echo)" r; body
    assert_contains "$v" 'content-length=9'; assert_contains "$v" 'content-type=text/plain'
}
test_redirects_change_the_method_as_requests_does() {
    rq_need && return 0
    net.http.requests.request POST -d a=1 "$(rq_u /see-other)" r; body
    assert_contains "$v" method=GET; assert_contains "$v" 'body='
    case $v in *content-length*) fail "no body after a 303" ;; esac
    net.http.requests.request POST -d a=1 "$(rq_u /moved)" r; body; assert_contains "$v" method=GET
    net.http.requests.request POST -d a=1 "$(rq_u /temporary)" r; body
    assert_contains "$v" method=POST; assert_contains "$v" body=a=1
}
test_auth_not_sent_to_another_host() {
    rq_need && return 0
    net.http.requests.request GET -a u:p "http://localhost:$RQ_PORT/elsewhere" r; body
    assert_contains "$v" "host=127.0.0.1:$RQ_PORT"
    case $v in *authorization*) fail "credentials went to another host after a redirect" ;; esac
    net.http.requests.request GET -a u:p -b 'c=1' "$(rq_u /echo)" r; body
    assert_contains "$v" authorization=Basic; assert_contains "$v" 'cookie=c=1'
}
test_body_cut_short_and_bad_chunks() {
    rq_need && return 0
    net.http.requests.request GET "$(rq_u /length-mismatch)" r; assert_eq 1 $?
    g error; assert_contains "$v" 'length mismatch'
    net.http.requests.request GET "$(rq_u /bad-chunk)" r; assert_eq 1 $?
    net.http.requests.request GET "$(rq_u /no-content-length)" r; assert_eq 0 $?; body; assert_eq 'close-delimited body' "$v"
    net.http.requests.request GET "$(rq_u /informational)" r; body; assert_eq 'after hints' "$v"
    net.http.requests.request GET "$(rq_u /no-content)" r; g status_code; assert_eq 204 "$v"; g size; assert_eq 0 "$v"
}
test_https_openssl_one_connection() {
    need_https && return 0
    net.http.requests.session S -E openssl -C ca.pem
    net.http.requests.get -s S "$(rq_s /conns)" r; assert_eq 0 $?; body; assert_eq 1 "$v"
    net.http.requests.post -s S -d z=9 "$(rq_s /echo)" r; body; assert_contains "$v" body=z=9
    net.http.requests.get -s S "$(rq_s /cookie/set)" r
    net.http.requests.get -s S "$(rq_s /echo)" r; body; assert_contains "$v" 'sec=yes' "Secure cookies go over https"
    net.http.requests.get -s S "$(rq_s /conns)" r; body; assert_eq 1 "$v" "one TLS connection"
}
test_https_certificate_errors() {
    need_https && return 0
    net.http.requests.get -C other.pem "$(rq_s /)" r; assert_eq 1 $?
    g error_type; assert_eq SSLError "$v"
    net.http.requests.get -k "$(rq_s /)" r; assert_eq 0 $?
}
test_https_shell_engine_keeps_the_connection() {
    need_https && return 0
    net.http.requests.session S -E shell -C ca.pem
    net.http.requests.get -s S "$(rq_s /)" r; assert_eq 0 $?; body; assert_eq 'hello from bashcurl tests' "$v"
    net.http.requests.get -s S "$(rq_s /chunked)" r; body; assert_eq chunked-body "$v"
    net.http.requests.get -s S "$(rq_s /conns)" r; body; assert_eq 1 "$v" "one handshake for three requests"
    net.http.requests.get -s S -t 1 "$(rq_s /)" r; assert_eq 1 $?; g error_type; assert_eq Timeout "$v"
}
# allheaders: every response's status line and headers, redirects included, each block ended by an
# empty line (curl -D)
test_allheaders() {
    rq_need && return 0
    net.http.requests.get "$(rq_u /redirect)" r; assert_eq 0 $?
    g allheaders
    case $v in "HTTP/1.1 302 "*"${RQ_NL}Location: /final$RQ_NL"*"$RQ_NL${RQ_NL}HTTP/1.1 200 "*"$RQ_NL$RQ_NL") ;; *) fail "allheaders: [$v]" ;; esac
    g headers; case $v in *Location*) fail "headers are the final response's only" ;; esac
}
test_verbose_trace() {
    rq_need && return 0
    run "net.http.requests.get -v '$(rq_u /redirect)' r"
    assert_eq 0 "$RC"
    assert_contains "$ERR" "> GET $(rq_u /redirect)"
    assert_contains "$ERR" "> Host: 127.0.0.1:$RQ_PORT"
    assert_contains "$ERR" '< HTTP/1.1 302 '
    assert_contains "$ERR" "* redirect -> $(rq_u /final)"
    assert_contains "$ERR" '< HTTP/1.1 200 '
    assert_contains "$ERR" '* connected to 127.0.0.1'
    run "net.http.requests.get '$(rq_u /)' r"; assert_empty "$ERR" "no trace without -v"
}
# -c: a connect time limit.  Over openssl, against a server that accepts and never answers, the
# handshake does not start: ConnectTimeout.  Over plain http it is the connect program's (nc -w)
test_connect_timeout() {
    rq_need && return 0
    net.http.requests.get -c 3 "$(rq_u /)" r; assert_eq 0 $?; body; assert_eq 'hello from bashcurl tests' "$v"
    have_openssl || return 0
    net_fixture stall || { fail 'no fixture'; return; }
    net.http.requests.get -k -c 0.5 "https://127.0.0.1:$NET_PORT/" r; assert_eq 1 $?
    g error_type; assert_eq ConnectTimeout "$v"
    servers_stop
}
# a time limit makes every shell use the helper (net.tcp.tool's program between FIFOs): each one installed
test_each_connect_program() {
    rq_need && return 0
    for p in nc ncat socat; do
        command -v "$p" >/dev/null 2>&1 || continue
        SHLIBS_CFG_net_tcp_tool=$p
        net.http.requests.get -t 5 "$(rq_u /)" r; assert_eq 0 $? "$p"; body; assert_eq 'hello from bashcurl tests' "$v" "$p"
        net.http.requests.post -t 5 -d z=9 "$(rq_u /echo)" r; body; assert_contains "$v" body=z=9 "$p"
        net.http.requests.get -t 0.3 "$(rq_u /delay)" r; assert_eq 1 $? "$p: the time limit"; g error_type; assert_eq Timeout "$v" "$p"
    done
    SHLIBS_CFG_net_tcp_tool=auto
}
test_bad_arguments() {
    assert_rc 2 'net.http.requests.request'
    assert_rc 2 'net.http.requests.request GET http://x/'
    assert_rc 2 "net.http.requests.request 'G T' http://x/ r"
    assert_rc 2 'net.http.requests.request GET -d a -j b http://x/ r'
    cr=$(printf '\r')
    assert_rc 2 "net.http.requests.request GET -H 'X: a$cr' http://x/ r"
    assert_rc 2 'net.http.requests.request GET http://x/ __nrq_r'
    assert_rc 2 'net.http.requests.request GET -c x http://x/ r'
}

test_perf() {
    rq_need && return 0
    net.http.requests.session S
    case $TEST_SHELL in sh|bash3) _budget=250000 ;; *) _budget=50000 ;; esac   # sh, bash 3.2: the portable map, perl's clock
    assert_perf "$_budget" 10 "net.http.requests.request POST -s S -d a=1 $(rq_u /echo) r" 'a POST on a kept connection'
}
