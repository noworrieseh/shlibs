# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.requests
# import: data.map
. "$TEST_ROOT/test/support/requests.sh"

teardown() { net.http.requests.close S 2>/dev/null; rq_stop; }
g() { data.map.get r "$1" v; }
body() { net.http.requests.text r v; v=${v%"$RQ_NL"}; }
# the shell TLS engine's checks take seconds in shell code: bash and zsh only
need_tls() {
    case $TEST_SHELL in bash|zsh) ;; *) skip_on "$TEST_SHELL" "the shell TLS engine's checks are slow here"; return 0 ;; esac
    have_openssl && net_have_python && net.tls.available && rq_https_server && return 1
    skip_on "$TEST_SHELL" "openssl, python3 and the shell TLS engine are needed"; return 0
}

test_nothing_pending() {
    net.http.requests.session S
    assert_rc 0 'net.http.requests.verify S'
    assert_rc 2 'net.http.requests.verify'
    assert_rc 2 'net.http.requests.verify nothing'
}
test_background_check() {
    need_tls && return 0
    net.http.requests.session S -B -E shell -C ca.pem
    rq_o session S; net.http.requests.get "$(rq_s /)" O r; assert_eq 0 $?; body; assert_eq 'hello from bashcurl tests' "$v"
    g unverified; assert_eq 1 "$v" "the check runs in the background"
    rq_o session S; net.http.requests.get "$(rq_s /conns)" O r; body; assert_eq 1 "$v" "one connection"
    net.http.requests.verify S; assert_eq 0 $?
    rq_o session S; net.http.requests.get "$(rq_s /conns)" O r; g unverified; assert_eq 0 "$v" "checked"
}
test_background_wrong_ca() {
    need_tls && return 0
    net.http.requests.session S -B -E shell -C other.pem
    rq_o session S; net.http.requests.get "$(rq_s /)" O r; assert_eq 0 $? "the response comes first"
    net.http.requests.verify S; assert_eq 1 $?
    data.map.get S error v; assert_contains "$v" 'certificate check failed'
    net.http.requests.close S
    rq_o verify false; net.http.requests.get "$(rq_s /conns)" O r; body; assert_eq 2 "$v" "the failed connection was closed"
}
# a reconnect to a chain the session has checked checks only its signature
test_reconnect_to_the_same_chain() {
    need_tls && return 0
    net.http.requests.session S -E shell -C ca.pem
    rq_o session S; net.http.requests.get "$(rq_s /ka/close)" O r; assert_eq 0 $?
    rq_o session S; net.http.requests.get "$(rq_s /conns)" O r; assert_eq 0 $?; body; assert_eq 2 "$v" "a second connection"
    data.map.get S__tls chains v
    case $v in *'|ca.pem|'*'|'*'|ca.pem|'*) fail "the chain was counted twice" ;; esac
}

test_perf() {
    net.http.requests.session S
    case $TEST_SHELL in dash|bash3) _budget=5000 ;; *) _budget=2000 ;; esac
    assert_perf "$_budget" 50 'net.http.requests.verify S' 'nothing pending'
}
