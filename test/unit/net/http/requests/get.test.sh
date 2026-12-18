# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.requests
# import: data.map
. "$TEST_ROOT/test/support/requests.sh"

setup() { net_have_python && rq_server; }
teardown() { rq_stop; }
g() { data.map.get r "$1" v; }

test_get_text() {
    rq_need && return 0
    net.http.requests.get "$(rq_u /)" '' r; assert_eq 0 $?
    g status_code; assert_eq 200 "$v"
    g reason; assert_eq OK "$v"
    g ok; assert_eq 1 "$v"
    g size; assert_eq 26 "$v"
    net.http.requests.text r t; assert_eq 'hello from bashcurl tests
' "$t"
}
test_params_map_and_string() {
    rq_need && return 0
    data.map.global P; data.map.set P q 'a b&c'
    rq_o params P; net.http.requests.get "$(rq_u /query)" O r; net.http.requests.text r t; assert_eq 'q=a%20b%26c
' "$t"
    rq_o params 'x=1'; net.http.requests.get "$(rq_u '/query?y=2')" O r; net.http.requests.text r t; assert_eq 'y=2&x=1
' "$t"
}
test_follows_redirects() {
    rq_need && return 0
    net.http.requests.get "$(rq_u /redirect)" '' r
    g url; assert_eq "$(rq_u /final)" "$v"
    g history; assert_eq "302 $(rq_u /redirect)
" "$v"
    rq_o allow_redirects false; net.http.requests.get "$(rq_u /redirect)" O r
    g status_code; assert_eq 302 "$v"
}
test_redirect_limit() {
    rq_need && return 0
    net.http.requests.session S -M 3
    rq_o session S; net.http.requests.get "$(rq_u /redirect/loop)" O r; assert_eq 1 $?
    g error_type; assert_eq TooManyRedirects "$v"
    net.http.requests.close S
}
test_http_error_is_a_response() {
    rq_need && return 0
    net.http.requests.get "$(rq_u /status/404)" '' r; assert_eq 0 $?
    g ok; assert_eq 0 "$v"
}
test_connection_refused() {
    net.http.requests.get http://127.0.0.1:1/ '' r; assert_eq 1 $?
    g error_type; assert_eq ConnectionError "$v"
    g error; assert_contains "$v" 'failed to connect'
}
test_bad_url() {
    net.http.requests.get ftp://x/ '' r; assert_eq 1 $?
    g error_type; assert_eq InvalidSchema "$v" 'a scheme other than http and https'
    net.http.requests.get http:// '' r; assert_eq 1 $?
    g error_type; assert_eq InvalidURL "$v"
}
test_bad_arguments() {
    assert_rc 2 'net.http.requests.get'
    assert_rc 2 'net.http.requests.get http://x/'
    assert_rc 2 "net.http.requests.get http://x/ '' 'bad name'"
    assert_rc 2 'rq_o bogus x; net.http.requests.get http://x/ O r'
    assert_rc 2 'rq_o session NOSESSION; net.http.requests.get http://x/ O r'
    assert_rc 2 'rq_o timeout abc; net.http.requests.get http://x/ O r'
}
test_binary_body_to_file() {
    rq_need && return 0
    rq_o output out.bin; net.http.requests.get "$(rq_u /binary)" O r
    g body; assert_eq out.bin "$v"
    assert_eq 6 "$(wc -c <out.bin | tr -d ' ')"
    assert_eq '00 01 02 ff 41 00' "$(od -An -tx1 out.bin | tr -s ' ' | sed 's/^ //;s/ $//')"
}

test_perf() {
    rq_need && return 0
    net.http.requests.session S
    rq_o session S; net.http.requests.get "$(rq_u /)" O r
    case $TEST_SHELL in
        dash|bash3) _budget=250000 ;;   # the portable map and dd; sh also runs nc (once) and perl's clock
        *) _budget=50000 ;;
    esac
    rq_o session S
    assert_perf "$_budget" 10 "net.http.requests.get $(rq_u /) O r" 'a GET on a kept connection'
    net.http.requests.close S
}
