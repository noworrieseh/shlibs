# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.client
# import: cmd.cat
# import: data.array
. "$TEST_ROOT/test/support/net.sh"

setup() { net_have_python && http_server; }
teardown() { net.http.client.cleanup; servers_stop; }
need() { net_have_python && return 1; skip_on "$TEST_SHELL" "python3 is needed for the test server"; return 0; }
u() { printf 'http://127.0.0.1:%s%s' "$HTTP_PORT" "$1"; }
body() { cmd.cat "$HTTP_BODY"; }

test_get() {
    need && return 0
    net.http.client.fetch "$(u /)"; assert_eq 0 $? "$HTTP_ERROR"
    assert_eq 200 "$HTTP_STATUS"
    assert_eq 'hello from bashcurl tests' "$(body)"
    assert_eq 26 "$HTTP_SIZE"
    net.http.client.header content-type v; assert_eq text/plain "$v"
}
test_request_headers_and_echo() {
    need && return 0
    net.http.client.fetch -H 'X-Test: yes' -A agent/1 "$(u /echo)"
    b=$(body)
    assert_contains "$b" 'method=GET'
    assert_contains "$b" 'x-test=yes'
    assert_contains "$b" 'user-agent=agent/1'
    assert_contains "$b" "host=127.0.0.1:$HTTP_PORT"
}
test_post_data_and_file() {
    need && return 0
    net.http.client.fetch -d 'a=1&b=2' "$(u /echo)"
    b=$(body)
    assert_contains "$b" 'method=POST'
    assert_contains "$b" 'body=a=1&b=2'
    assert_contains "$b" 'content-type=application/x-www-form-urlencoded'
    assert_contains "$b" 'content-length=7'
    printf 'from file' >data
    net.http.client.fetch -X PUT -H 'Content-Type: text/plain' -f data "$(u /echo)"
    b=$(body)
    assert_contains "$b" 'method=PUT'
    assert_contains "$b" 'body=from file'
    assert_contains "$b" 'content-type=text/plain'
    assert_contains "$b" 'content-length=9'
    # a symlink is measured at its target, the bytes that are sent
    ln -s data link
    net.http.client.fetch -X PUT -f link "$(u /echo)"
    b=$(body)
    assert_contains "$b" 'body=from file'
    assert_contains "$b" 'content-length=9'
}
test_basic_auth() { need && return 0; net.http.client.fetch -u user:pass "$(u /echo)"; assert_contains "$(body)" 'authorization=Basic dXNlcjpwYXNz'; }
test_redirects() {
    need && return 0
    net.http.client.fetch "$(u /redirect)"; assert_eq 302 "$HTTP_STATUS" "not followed without -L"
    net.http.client.fetch -L "$(u /redirect)"; assert_eq 200 "$HTTP_STATUS"; assert_eq final "$(body)"; assert_eq "$(u /final)" "$HTTP_URL"
    net.http.client.fetch -L "$(u /a/b/redirect)"; assert_eq 'relative final' "$(body)"
    net.http.client.fetch -L "$(u /redirect/absolute)"; assert_eq final "$(body)"
    net.http.client.fetch -L "$(u /redirect/scheme-relative)"; assert_eq final "$(body)"
    net.http.client.fetch -L "$(u /redirect/no-location)"; assert_eq 302 "$HTTP_STATUS"
}
test_redirect_limit() {
    need && return 0
    net.http.client.fetch -L -M 3 "$(u /redirect/loop)"; assert_eq 1 $?; assert_eq 'too many redirects' "$HTTP_ERROR"
}
test_all_headers_include_redirects() {
    need && return 0
    net.http.client.fetch -L "$(u /redirect)"
    data.array.get HTTP_ALLHEADERS 0 v; assert_contains "$v" 302
    data.array.join HTTP_ALLHEADERS '|' all; assert_contains "$all" '200 OK'
}
test_chunked() {
    need && return 0
    net.http.client.fetch "$(u /chunked)"; assert_eq chunked-body "$(body)"
    net.http.client.fetch "$(u /chunked-ext)"; assert_eq chunked-body "$(body)"
    net.http.client.fetch "$(u /bad-chunk)"; assert_eq 1 $?; assert_eq 'malformed chunked response' "$HTTP_ERROR"
    net.http.client.fetch "$(u /truncated-chunk)"; assert_eq 1 $?
}
test_binary_body() {
    need && return 0
    net.http.client.fetch "$(u /binary)"
    printf '\000\001\002\377A\000' >want
    assert_ok "cmp -s want '$HTTP_BODY'"
}
test_statuses_and_bodies() {
    need && return 0
    net.http.client.fetch "$(u /status/404)"; assert_eq 0 $?; assert_eq 404 "$HTTP_STATUS"; assert_eq 'not found' "$(body)"
    net.http.client.fetch "$(u /empty)"; assert_eq 0 "$HTTP_SIZE"
    net.http.client.fetch "$(u /no-content-length)"; assert_eq 'close-delimited body' "$(body)"
    net.http.client.fetch "$(u /no-content)"; assert_eq 204 "$HTTP_STATUS"; assert_eq 0 "$HTTP_SIZE"
    net.http.client.fetch -X HEAD "$(u /)"; assert_eq 200 "$HTTP_STATUS"; assert_eq 0 "$HTTP_SIZE"
    net.http.client.fetch "$(u /informational)"; assert_eq 200 "$HTTP_STATUS"; assert_eq 'after hints' "$(body)"
}
test_protocol_errors() {
    need && return 0
    net.http.client.fetch "$(u /upgrade)"; assert_eq 1 $?; assert_eq 'HTTP protocol upgrades are not supported' "$HTTP_ERROR"
    net.http.client.fetch "$(u /length-mismatch)"; assert_eq 1 $?; assert_contains "$HTTP_ERROR" 'length mismatch'
    net.http.client.fetch "$(u /malformed-status)"; assert_eq 1 $?; assert_contains "$HTTP_ERROR" 'malformed response'
    net.http.client.fetch "$(u /close)"; assert_eq 1 $?; assert_contains "$HTTP_ERROR" 'empty response'
}
test_connection_refused() { net.http.client.fetch http://127.0.0.1:1/; assert_eq 1 $?; assert_eq 'failed to connect to 127.0.0.1:1' "$HTTP_ERROR"; }
# -T shell imports net.tls.fetch inside net.http.client.fetch, after net.http.client.fetch was read, so net.http.client.fetch must call
# __net_tls_fetch: the alias net.tls.fetch does not exist for it (command not found).  This file must not
# import tls, or the alias would exist in advance and hide that.  The error must be the engine's own.
test_shell_engine_is_reached() {
    net.http.client.fetch -T shell -k https://127.0.0.1:1/; assert_eq 1 $?
    case $TEST_SHELL in
        bash|bash3|zsh|dash) assert_eq 'failed to connect to 127.0.0.1:1' "$HTTP_ERROR" ;;   # the pure-shell engine runs
        *)    assert_eq 'the shell TLS engine is not available in this shell' "$HTTP_ERROR" ;;
    esac
}
test_time_limits() {
    need && return 0
    net.http.client.fetch -m 0.2 "$(u /delay)"; assert_eq 1 $?; assert_eq 'maximum time exceeded' "$HTTP_ERROR"
    net.http.client.fetch -m 5 -c 3 "$(u /delay)"; assert_eq 0 $? "$HTTP_ERROR"; assert_eq delayed "$(body)"
}
test_cookies() {
    need && return 0
    net.http.client.fetch -j jar "$(u /cookies/set)"
    assert_contains "$(cat jar)" sid
    net.http.client.fetch -b jar "$(u /echo)"
    b=$(body)
    assert_contains "$b" 'cookie=sid=abc'
    case $b in *limited*) fail 'path-limited cookie sent to /echo' ;; esac
    case $b in *secure=yes*) fail 'secure cookie sent over http' ;; esac
    net.http.client.fetch -b jar "$(u /only/echo)"; assert_contains "$(body)" 'limited=x'
    net.http.client.fetch -b 'a=1; b=2' "$(u /echo)"; assert_contains "$(body)" 'cookie=a=1; b=2'
}
test_explicit_proxy_sends_an_absolute_target() {
    need && return 0
    net.http.client.fetch -x "127.0.0.1:$HTTP_PORT" http://example.invalid/echo
    assert_contains "$(body)" 'target=http://example.invalid/echo'
}
test_invalid_urls() { net.http.client.fetch 'nope'; assert_eq 1 $?; assert_contains "$HTTP_ERROR" 'invalid URL'; net.http.client.fetch ftp://x/; assert_eq 'unsupported scheme: ftp' "$HTTP_ERROR"; }
test_cleanup_removes_the_body() { need && return 0; net.http.client.fetch "$(u /)"; f=$HTTP_BODY; net.http.client.cleanup; assert_no_file "$f"; assert_eq '' "$HTTP_BODY"; }
test_bad_options() {
    assert_rc 2 "net.http.client.fetch"
    assert_rc 2 "net.http.client.fetch -Z http://x/"
    assert_rc 2 "net.http.client.fetch -T gnutls http://x/"
    assert_rc 2 "net.http.client.fetch -m x http://x/"
    assert_rc 2 "net.http.client.fetch -X 'G ET' http://x/"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    need && return 0
    case $TEST_SHELL in
        dash|bash3) _budget=200000 ;;   # nc, tr, sed, dd: tens of processes
        *) _budget=50000 ;;
    esac
    assert_perf "$_budget" 5 "net.http.client.fetch '$(u /)'"
}