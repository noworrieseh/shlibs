# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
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
    rq_o data x; net.http.requests.request put "$(rq_u /echo)" O r; assert_eq 0 $?
    body; assert_contains "$v" method=PUT; assert_contains "$v" body=x
    g request_method; assert_eq PUT "$v"
}
test_json_and_form_bodies() {
    rq_need && return 0
    rq_o json '{"a": 1}'; net.http.requests.request POST "$(rq_u /echo)" O r; body
    assert_contains "$v" 'body={"a": 1}'; assert_contains "$v" 'content-type=application/json'
    json.parse J '{"name":"x y","list":[1,true]}'
    rq_o json J; net.http.requests.request POST "$(rq_u /echo)" O r; body
    assert_contains "$v" 'body={"name":"x y","list":[1,true]}' "a json document is sent as compact JSON"
    json.get J .list R
    rq_o json R; net.http.requests.request POST "$(rq_u /echo)" O r; body
    assert_contains "$v" 'body=[1,true]' "a reference: its value"
    json.free R; json.free J
    data.map.global F; data.map.set F name 'A B'; data.map.set F x '&'
    rq_o data F; net.http.requests.request POST "$(rq_u /echo)" O r; body
    assert_contains "$v" 'content-type=application/x-www-form-urlencoded'
    assert_contains "$v" 'name=A%20B'; assert_contains "$v" 'x=%26'
    printf 'from\nfile' >data
    rq_o data_file data headers 'Content-Type: text/plain'; net.http.requests.request POST "$(rq_u /echo)" O r; body
    assert_contains "$v" 'content-length=9'; assert_contains "$v" 'content-type=text/plain'
}
test_redirects_change_the_method_as_requests_does() {
    rq_need && return 0
    rq_o data a=1; net.http.requests.request POST "$(rq_u /see-other)" O r; body
    assert_contains "$v" method=GET; assert_contains "$v" 'body='
    case $v in *content-length*) fail "no body after a 303" ;; esac
    rq_o data a=1; net.http.requests.request POST "$(rq_u /moved)" O r; body; assert_contains "$v" method=GET
    rq_o data a=1; net.http.requests.request POST "$(rq_u /temporary)" O r; body
    assert_contains "$v" method=POST; assert_contains "$v" body=a=1
}
test_auth_not_sent_to_another_host() {
    rq_need && return 0
    rq_o auth u:p; net.http.requests.request GET "http://localhost:$RQ_PORT/elsewhere" O r; body
    assert_contains "$v" "host=127.0.0.1:$RQ_PORT"
    case $v in *authorization*) fail "credentials went to another host after a redirect" ;; esac
    rq_o auth u:p cookies 'c=1'; net.http.requests.request GET "$(rq_u /echo)" O r; body
    assert_contains "$v" authorization=Basic; assert_contains "$v" 'cookie=c=1'
}
test_body_cut_short_and_bad_chunks() {
    rq_need && return 0
    net.http.requests.request GET "$(rq_u /length-mismatch)" '' r; assert_eq 1 $?
    g error; assert_contains "$v" 'length mismatch'
    net.http.requests.request GET "$(rq_u /bad-chunk)" '' r; assert_eq 1 $?
    net.http.requests.request GET "$(rq_u /no-content-length)" '' r; assert_eq 0 $?; body; assert_eq 'close-delimited body' "$v"
    net.http.requests.request GET "$(rq_u /informational)" '' r; body; assert_eq 'after hints' "$v"
    net.http.requests.request GET "$(rq_u /no-content)" '' r; g status_code; assert_eq 204 "$v"; g size; assert_eq 0 "$v"
}
test_https_ext_one_connection() {
    need_https && return 0
    net.http.requests.session S -E ext -C ca.pem
    rq_o session S; net.http.requests.get "$(rq_s /conns)" O r; assert_eq 0 $?; body; assert_eq 1 "$v"
    rq_o session S data z=9; net.http.requests.post "$(rq_s /echo)" O r; body; assert_contains "$v" body=z=9
    rq_o session S; net.http.requests.get "$(rq_s /cookie/set)" O r
    rq_o session S; net.http.requests.get "$(rq_s /echo)" O r; body; assert_contains "$v" 'sec=yes' "Secure cookies go over https"
    rq_o session S; net.http.requests.get "$(rq_s /conns)" O r; body; assert_eq 1 "$v" "one TLS connection"
}
test_https_certificate_errors() {
    need_https && return 0
    rq_o verify other.pem; net.http.requests.get "$(rq_s /)" O r; assert_eq 1 $?
    g error_type; assert_eq SSLError "$v"
    rq_o verify false; net.http.requests.get "$(rq_s /)" O r; assert_eq 0 $?
}
test_https_shell_engine_keeps_the_connection() {
    skip_on ksh 'the shell TLS engine does not run in ksh93 yet (net.tls.available)' && return 0
    need_https && return 0
    net.http.requests.session S -E shell -C ca.pem
    rq_o session S; net.http.requests.get "$(rq_s /)" O r; assert_eq 0 $?; body; assert_eq 'hello from bashcurl tests' "$v"
    rq_o session S; net.http.requests.get "$(rq_s /chunked)" O r; body; assert_eq chunked-body "$v"
    rq_o session S; net.http.requests.get "$(rq_s /conns)" O r; body; assert_eq 1 "$v" "one handshake for three requests"
    rq_o session S timeout 1; net.http.requests.get "$(rq_s /)" O r; assert_eq 1 $?; g error_type; assert_eq ValueError "$v" "the shell engine has no time limits: a request it cannot make"
}
# an https proxy is a CONNECT the shell engine makes itself: one TLS connection kept through the tunnel,
# with the real host as its server name
test_https_shell_engine_through_proxy() {
    skip_on ksh 'the shell TLS engine does not run in ksh93 yet (net.tls.available)' && return 0
    need_https && return 0
    skip_if_busy "the proxy fixture closes a tunnel idle for 120 s, and the shell TLS engine can be slower" && return 0
    rq_connect_proxy || { fail 'no CONNECT proxy fixture'; return; }
    net.http.requests.session S -E shell -C ca.pem -x "http://127.0.0.1:$RQ_PROXY_PORT"
    rq_o session S; net.http.requests.get "$(rq_s /)" O r; assert_eq 0 $?
    body; assert_eq 'hello from bashcurl tests' "$v"
    rq_o session S; net.http.requests.get "$(rq_s /conns)" O r; assert_eq 0 $?
    body; assert_eq 1 "$v" "one handshake through the tunnel"
    net.http.requests.close S
}
# a proxy that cannot be reached is a reported ConnectionError that names the proxy, never a silent move
# to the ext engine
test_https_shell_engine_proxy_down() {
    skip_on ksh 'the shell TLS engine does not run in ksh93 yet (net.tls.available)' && return 0
    need_https && return 0
    rq_o proxy 'http://127.0.0.1:1' verify ca.pem engine shell
    net.http.requests.get "$(rq_s /)" O r; assert_eq 1 $?
    g error_type; assert_eq ConnectionError "$v"
    g error; assert_contains "$v" 'failed to connect to proxy 127.0.0.1:1'
}
# allheaders: every response's status line and headers, redirects included, each block ended by an
# empty line (curl -D)
test_allheaders() {
    rq_need && return 0
    net.http.requests.get "$(rq_u /redirect)" '' r; assert_eq 0 $?
    g allheaders
    case $v in "HTTP/1.1 302 "*"${RQ_NL}Location: /final$RQ_NL"*"$RQ_NL${RQ_NL}HTTP/1.1 200 "*"$RQ_NL$RQ_NL") ;; *) fail "allheaders: [$v]" ;; esac
    g headers; case $v in *Location*) fail "headers are the final response's only" ;; esac
}
test_verbose_trace() {
    rq_need && return 0
    run "rq_o trace true; net.http.requests.get '$(rq_u /redirect)' O r"
    assert_eq 0 "$RC"
    assert_contains "$ERR" "> GET $(rq_u /redirect)"
    assert_contains "$ERR" "> Host: 127.0.0.1:$RQ_PORT"
    assert_contains "$ERR" '< HTTP/1.1 302 '
    assert_contains "$ERR" "* redirect -> $(rq_u /final)"
    assert_contains "$ERR" '< HTTP/1.1 200 '
    assert_contains "$ERR" '* connected to 127.0.0.1'
    run "net.http.requests.get '$(rq_u /)' '' r"; assert_empty "$ERR" "no trace without -v"
}
# -c: a connect time limit.  Over ext, against a server that accepts and never answers, the
# handshake does not start: ConnectTimeout.  Over plain http it is the connect program's (nc -w)
test_connect_timeout() {
    rq_need && return 0
    rq_o connect_timeout 3; net.http.requests.get "$(rq_u /)" O r; assert_eq 0 $?; body; assert_eq 'hello from bashcurl tests' "$v"
    have_openssl || return 0
    net_fixture stall || { fail 'no fixture'; return; }
    rq_o verify false connect_timeout 0.5 engine ext; net.http.requests.get "https://127.0.0.1:$NET_PORT/" O r; assert_eq 1 $?
    g error_type; assert_eq ConnectTimeout "$v"
    rq_o verify false connect_timeout 0.5; net.http.requests.get "https://127.0.0.1:$NET_PORT/" O r; assert_eq 1 $?
    g error_type
    case $TEST_SHELL in
        ksh) assert_eq ConnectTimeout "$v" 'the default engine is ext where the shell engine does not run' ;;
        *) assert_eq ValueError "$v" 'the default engine, shell, has no time limits: refused, not moved to ext' ;;
    esac
    servers_stop
}
# a time limit makes every shell use the helper (net.tcp.tool's program between FIFOs): each one installed
test_each_connect_program() {
    rq_need && return 0
    for p in nc ncat socat; do
        command -v "$p" >/dev/null 2>&1 || continue
        SHLIBS_CFG_net_tcp_tool=$p
        rq_o timeout 5; net.http.requests.get "$(rq_u /)" O r; assert_eq 0 $? "$p"; body; assert_eq 'hello from bashcurl tests' "$v" "$p"
        rq_o timeout 5 data z=9; net.http.requests.post "$(rq_u /echo)" O r; body; assert_contains "$v" body=z=9 "$p"
        rq_o timeout 0.3; net.http.requests.get "$(rq_u /delay)" O r; assert_eq 1 $? "$p: the time limit"; g error_type; assert_eq Timeout "$v" "$p"
    done
    SHLIBS_CFG_net_tcp_tool=auto
}
test_bad_arguments() {
    assert_rc 2 'net.http.requests.request'
    assert_rc 2 'net.http.requests.request GET http://x/'
    assert_rc 2 "net.http.requests.request 'G T' http://x/ '' r"
    assert_rc 2 'rq_o data a json b; net.http.requests.request GET http://x/ O r'
    cr=$(printf '\r')
    assert_rc 2 "rq_o headers 'X: a$cr'; net.http.requests.request GET http://x/ O r"
    assert_rc 2 "net.http.requests.request GET http://x/ '' __nrq_r"
    assert_rc 2 'rq_o connect_timeout x; net.http.requests.request GET http://x/ O r'
    assert_rc 2 "net.http.requests.request GET http://x/ NOTAMAP r"
}
# a refused option or value is status 2 with requests' exception name and why, before anything is sent
test_refused_options_say_why() {
    rq_o bogus x; net.http.requests.request GET http://x/ O r; assert_eq 2 $?
    g error_type; assert_eq TypeError "$v"; g error; assert_eq 'unknown option: bogus' "$v"
    rq_o timeout abc; net.http.requests.request GET http://x/ O r; assert_eq 2 $?
    g error_type; assert_eq ValueError "$v"; g error; assert_contains "$v" 'timeout must be a non-negative number'
    net.http.requests.request 'G T' http://x/ '' r; assert_eq 2 $?
    g error_type; assert_eq ValueError "$v"; g error; assert_eq 'invalid method: G T' "$v"
    rq_o engine gnutls; net.http.requests.request GET http://x/ O r; assert_eq 2 $?
    g error; assert_contains "$v" 'unsupported TLS engine: gnutls'
    rq_o allow_redirects maybe; net.http.requests.request GET http://x/ O r; assert_eq 2 $?
    g error_type; assert_eq ValueError "$v"
    cr=$(printf '\r')
    rq_o headers "X: a${cr}b"; net.http.requests.request GET http://x/ O r; assert_eq 2 $?
    g error_type; assert_eq InvalidHeader "$v"
    rq_o headers 'X: a
b'; net.http.requests.request GET http://x/ O r; assert_eq 2 $? 'a value with a newline is two lines, the second no header'
    g error_type; assert_eq InvalidHeader "$v"
    data.map.global HM; data.map.set HM X "a
b"
    rq_o headers HM; net.http.requests.request GET http://x/ O r; assert_eq 2 $? 'a map value with a newline'
    g error_type; assert_eq InvalidHeader "$v"
}
test_headers_as_a_map() {
    net_have_python || return 0
    data.map.global HM; data.map.set HM X-Test mapped
    rq_o headers HM; net.http.requests.get "$(rq_u /headers)" O r; body; assert_contains "$v" 'x-test: mapped'
}
# error_cause: the finer reason one exception covers
test_error_cause() {
    net.http.requests.get http://127.0.0.1:1/ '' r; assert_eq 1 $?
    g error_type; assert_eq ConnectionError "$v"; g error_cause; assert_eq connect "$v"
    rq_o verify /no/such/ca.pem; net.http.requests.get https://127.0.0.1:1/ O r; assert_eq 1 $?
    g error_type; assert_eq OSError "$v"; g error_cause; assert_eq cafile "$v"
    rq_o verify /no/such/ca.pem; net.http.requests.get http://127.0.0.1:1/ O r
    g error_cause; assert_eq connect "$v" 'the CA bundle is not opened for http'
    CURL_CA_BUNDLE=/no/such/ca.pem; net.http.requests.get https://127.0.0.1:1/ '' r; unset CURL_CA_BUNDLE
    g error_cause; assert_eq cafile "$v" '$CURL_CA_BUNDLE (trust_env)'
    rq_o trust_env false; CURL_CA_BUNDLE=/no/such/ca.pem; net.http.requests.get https://127.0.0.1:1/ O r; unset CURL_CA_BUNDLE
    g error_cause; assert_ne cafile "$v" 'trust_env false: the environment is not read'
}

test_perf() {
    rq_need && return 0
    net.http.requests.session S
    case $TEST_SHELL in sh|bash3) _budget=250000 ;; *) _budget=50000 ;; esac   # sh, bash 3.2: the portable map, perl's clock
    rq_o session S data a=1
    assert_perf "$_budget" 10 "net.http.requests.request POST $(rq_u /echo) O r" 'a POST on a kept connection'
}
