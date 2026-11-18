# import: net.http.fetch
# import: net.http.verify
# import: net.http.close
# import: cmd.cat
. "$TEST_ROOT/test/unit/net/tls/_helpers.sh"

teardown() { net.http.close; servers_stop; }
get() { net.http.fetch -K -T bash "$@"; }

test_nothing_pending() { assert_rc 0 'net.http.verify'; assert_eq 0 "$HTTP_UNVERIFIED"; }
test_one_connection_then_verified() {
    only_pure || return 0
    ka_ready || { skip_on "$TEST_SHELL" "openssl and python3 are needed for the test server" && return 0; }
    get -C ca.pem "https://localhost:$HTTPS_PORT/"; assert_eq 0 $? "$HTTP_ERROR"
    assert_eq 1 "$HTTP_UNVERIFIED" "the check runs in the background"
    assert_eq 'hello from bashcurl tests' "$(cmd.cat "$HTTP_BODY")"
    get -C ca.pem "https://localhost:$HTTPS_PORT/chunked"; assert_eq 'chunked-body' "$(cmd.cat "$HTTP_BODY")"
    get -C ca.pem "https://localhost:$HTTPS_PORT/conns"; assert_eq 1 "$(cmd.cat "$HTTP_BODY")" "one connection"
    net.http.verify; assert_eq 0 $? "$HTTP_ERROR"; assert_eq 0 "$HTTP_UNVERIFIED"
}
test_reconnects_after_close() {
    only_pure || return 0
    ka_ready || return 0
    get -k "https://localhost:$HTTPS_PORT/ka/close"; assert_eq 0 $? "$HTTP_ERROR"
    get -k "https://localhost:$HTTPS_PORT/conns"; assert_eq 2 "$(cmd.cat "$HTTP_BODY")" "a new connection after Connection: close"
    assert_eq 0 "$HTTP_UNVERIFIED" "-k: nothing to check"
}
test_reconnect_to_the_same_chain_is_verified() {
    # the second connection's check skips the chain (-s: the same chain is being checked already) and
    # must still find the leaf's key, in a process where the full check never ran
    only_pure || return 0
    ka_ready || return 0
    get -C ca.pem "https://localhost:$HTTPS_PORT/"; assert_eq 0 $? "$HTTP_ERROR"
    get -C ca.pem "https://localhost:$HTTPS_PORT/ka/close"; assert_eq 0 $? "$HTTP_ERROR"
    get -C ca.pem "https://localhost:$HTTPS_PORT/conns"; assert_eq 2 "$(cmd.cat "$HTTP_BODY")" "a second connection"
    net.http.verify; assert_eq 0 $? "$HTTP_ERROR"; assert_eq 0 "$HTTP_UNVERIFIED"
}
test_wrong_ca() {
    only_pure || return 0
    ka_ready || return 0
    get -C other.pem "https://localhost:$HTTPS_PORT/"; assert_eq 0 $? "the response comes first"
    net.http.verify; assert_eq 1 $?; assert_contains "$HTTP_ERROR" 'certificate check failed'
}

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 250 200 'net.http.verify'; }   # nothing pending: the empty loop
