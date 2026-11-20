# import: net.requests
# import: data.map
# import: json
. "$TEST_ROOT/test/support/requests.sh"
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

setup() { net_have_python && rq_server; }
teardown() { net.requests.close S 2>/dev/null; rq_stop; }
g() { data.map.get r "$1" v; }
body() { net.requests.text r v; v=${v%"$RQ_NL"}; }
need_https() { have_openssl && net_have_python && rq_https_server && return 1; skip_on "$TEST_SHELL" "openssl and python3 are needed"; return 0; }

test_any_method() {
    rq_need && return 0
    net.requests.request put -d x "$(rq_u /echo)" r; assert_eq 0 $?
    body; assert_contains "$v" method=PUT; assert_contains "$v" body=x
    g request_method; assert_eq PUT "$v"
}
test_json_and_form_bodies() {
    rq_need && return 0
    net.requests.request POST -j '{"a": 1}' "$(rq_u /echo)" r; body
    assert_contains "$v" 'body={"a": 1}'; assert_contains "$v" 'content-type=application/json'
    json.parse J '{"name":"x y","list":[1,true]}'
    net.requests.request POST -j J "$(rq_u /echo)" r; body
    assert_contains "$v" 'body={"name":"x y","list":[1,true]}' "a json document is sent as compact JSON"
    json.get J .list R
    net.requests.request POST -j R "$(rq_u /echo)" r; body
    assert_contains "$v" 'body=[1,true]' "a reference: its value"
    json.free R; json.free J
    data.map.global F; data.map.set F name 'A B'; data.map.set F x '&'
    net.requests.request POST -d F "$(rq_u /echo)" r; body
    assert_contains "$v" 'content-type=application/x-www-form-urlencoded'
    assert_contains "$v" 'name=A%20B'; assert_contains "$v" 'x=%26'
    printf 'from\nfile' >data
    net.requests.request POST -f data -H 'Content-Type: text/plain' "$(rq_u /echo)" r; body
    assert_contains "$v" 'content-length=9'; assert_contains "$v" 'content-type=text/plain'
}
test_redirects_change_the_method_as_requests_does() {
    rq_need && return 0
    net.requests.request POST -d a=1 "$(rq_u /see-other)" r; body
    assert_contains "$v" method=GET; assert_contains "$v" 'body='
    case $v in *content-length*) fail "no body after a 303" ;; esac
    net.requests.request POST -d a=1 "$(rq_u /moved)" r; body; assert_contains "$v" method=GET
    net.requests.request POST -d a=1 "$(rq_u /temporary)" r; body
    assert_contains "$v" method=POST; assert_contains "$v" body=a=1
}
test_auth_not_sent_to_another_host() {
    rq_need && return 0
    net.requests.request GET -a u:p "http://localhost:$RQ_PORT/elsewhere" r; body
    assert_contains "$v" "host=127.0.0.1:$RQ_PORT"
    case $v in *authorization*) fail "credentials went to another host after a redirect" ;; esac
    net.requests.request GET -a u:p -b 'c=1' "$(rq_u /echo)" r; body
    assert_contains "$v" authorization=Basic; assert_contains "$v" 'cookie=c=1'
}
test_body_cut_short_and_bad_chunks() {
    rq_need && return 0
    net.requests.request GET "$(rq_u /length-mismatch)" r; assert_eq 1 $?
    g error; assert_contains "$v" 'cut short'
    net.requests.request GET "$(rq_u /bad-chunk)" r; assert_eq 1 $?
    net.requests.request GET "$(rq_u /no-content-length)" r; assert_eq 0 $?; body; assert_eq 'close-delimited body' "$v"
    net.requests.request GET "$(rq_u /informational)" r; body; assert_eq 'after hints' "$v"
    net.requests.request GET "$(rq_u /no-content)" r; g status_code; assert_eq 204 "$v"; g size; assert_eq 0 "$v"
}
test_https_openssl_one_connection() {
    need_https && return 0
    net.requests.session S -E openssl -C ca.pem
    net.requests.get -s S "$(rq_s /conns)" r; assert_eq 0 $?; body; assert_eq 1 "$v"
    net.requests.post -s S -d z=9 "$(rq_s /echo)" r; body; assert_contains "$v" body=z=9
    net.requests.get -s S "$(rq_s /cookie/set)" r
    net.requests.get -s S "$(rq_s /echo)" r; body; assert_contains "$v" 'sec=yes' "Secure cookies go over https"
    net.requests.get -s S "$(rq_s /conns)" r; body; assert_eq 1 "$v" "one TLS connection"
}
test_https_certificate_errors() {
    need_https && return 0
    net.requests.get -C other.pem "$(rq_s /)" r; assert_eq 1 $?
    g error_type; assert_eq SSLError "$v"
    net.requests.get -k "$(rq_s /)" r; assert_eq 0 $?
}
test_https_shell_engine_keeps_the_connection() {
    case $TEST_SHELL in bash|bash3|zsh) ;; *) skip_on "$TEST_SHELL" "the shell TLS engine needs bash or zsh" && return 0 ;; esac
    need_https && return 0
    net.requests.session S -E shell -C ca.pem
    net.requests.get -s S "$(rq_s /)" r; assert_eq 0 $?; body; assert_eq 'hello from bashcurl tests' "$v"
    net.requests.get -s S "$(rq_s /chunked)" r; body; assert_eq chunked-body "$v"
    net.requests.get -s S "$(rq_s /conns)" r; body; assert_eq 1 "$v" "one handshake for three requests"
    net.requests.get -s S -t 1 "$(rq_s /)" r; assert_eq 1 $?; g error_type; assert_eq Timeout "$v"
}
# a time limit makes every shell use the helper (net.tcp.tool's program between FIFOs): each one installed
test_each_connect_program() {
    rq_need && return 0
    for p in nc ncat socat; do
        command -v "$p" >/dev/null 2>&1 || continue
        SHLIBS_CFG_net_tcp_tool=$p
        net.requests.get -t 5 "$(rq_u /)" r; assert_eq 0 $? "$p"; body; assert_eq 'hello from bashcurl tests' "$v" "$p"
        net.requests.post -t 5 -d z=9 "$(rq_u /echo)" r; body; assert_contains "$v" body=z=9 "$p"
        net.requests.get -t 0.3 "$(rq_u /delay)" r; assert_eq 1 $? "$p: the time limit"; g error_type; assert_eq Timeout "$v" "$p"
    done
    SHLIBS_CFG_net_tcp_tool=auto
}
test_bad_arguments() {
    assert_rc 2 'net.requests.request'
    assert_rc 2 'net.requests.request GET http://x/'
    assert_rc 2 "net.requests.request 'G T' http://x/ r"
    assert_rc 2 'net.requests.request GET -d a -j b http://x/ r'
    cr=$(printf '\r')
    assert_rc 2 "net.requests.request GET -H 'X: a$cr' http://x/ r"
    assert_rc 2 'net.requests.request GET http://x/ __nrq_r'
}

test_perf() {
    rq_need && return 0
    net.requests.session S
    case $TEST_SHELL in sh|bash3) _budget=250000 ;; *) _budget=50000 ;; esac   # sh, bash 3.2: the portable map, perl's clock
    assert_perf "$_budget" 10 "net.requests.request POST -s S -d a=1 $(rq_u /echo) r" 'a POST on a kept connection'
}
