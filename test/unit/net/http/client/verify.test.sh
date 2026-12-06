# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.http.client.fetch
# import: net.http.client.verify
# import: net.http.client.close
# import: cmd.cat
. "$TEST_ROOT/test/unit/net/tls/_helpers.sh"

teardown() { net.http.client.close; servers_stop; }
get() { net.http.client.fetch -K -T shell "$@"; }

test_nothing_pending() { assert_rc 0 'net.http.client.verify'; assert_eq 0 "$HTTP_UNVERIFIED"; }
test_one_connection_then_verified() {
    only_pure || return 0
    ka_ready || { skip_on "$TEST_SHELL" "openssl and python3 are needed for the test server" && return 0; }
    get -C ca.pem "https://localhost:$HTTPS_PORT/"; assert_eq 0 $? "$HTTP_ERROR"
    assert_eq 1 "$HTTP_UNVERIFIED" "the check runs in the background"
    assert_eq 'hello from bashcurl tests' "$(cmd.cat "$HTTP_BODY")"
    get -C ca.pem "https://localhost:$HTTPS_PORT/chunked"; assert_eq 'chunked-body' "$(cmd.cat "$HTTP_BODY")"
    get -C ca.pem "https://localhost:$HTTPS_PORT/conns"; assert_eq 1 "$(cmd.cat "$HTTP_BODY")" "one connection"
    net.http.client.verify; assert_eq 0 $? "$HTTP_ERROR"; assert_eq 0 "$HTTP_UNVERIFIED"
}
# no -T: the shell engine where it can do the request (one kept connection with -K), ext when the
# request needs what the shell engine lacks (a time limit, a proxy) or the shell cannot run it.  To
# tell them apart, openssl is a function here that fails with nothing to say: "TLS connection failed"
# is what the ext client gives, "failed to connect to localhost:1" what the shell engine does
fake_openssl() { openssl() { return 1; }; __ext_tool_openssl_caps=; }
real_openssl() { unset -f openssl; __ext_tool_openssl_caps=; }
test_default_engine() {
    if ! only_pure; then
        fake_openssl; net.http.client.fetch -k https://localhost:1/; set -- $? "$HTTP_ERROR"; real_openssl
        assert_eq 1 "$1"; assert_eq 'TLS connection failed' "$2" "ext where the shell engine cannot run"
        return 0
    fi
    ka_ready || return 0
    net.http.client.fetch -K -C ca.pem "https://localhost:$HTTPS_PORT/"; assert_eq 0 $? "$HTTP_ERROR"
    net.http.client.fetch -K -C ca.pem "https://localhost:$HTTPS_PORT/conns"; assert_eq 1 "$(cmd.cat "$HTTP_BODY")" "the shell engine: one kept connection"
    net.http.client.verify; assert_eq 0 $? "$HTTP_ERROR"
    fake_openssl
    net.http.client.fetch -k https://localhost:1/; set -- "$HTTP_ERROR"
    net.http.client.fetch -k -m 5 https://localhost:1/; set -- "$@" "$HTTP_ERROR"
    no_proxy= NO_PROXY=
    net.http.client.fetch -k -x http://127.0.0.1:1 https://localhost:1/; set -- "$@" "$HTTP_ERROR"
    real_openssl
    assert_eq 'failed to connect to localhost:1' "$1" "the shell engine"
    assert_eq 'TLS connection failed' "$2" "a time limit: ext"
    assert_eq 'TLS connection failed' "$3" "a proxy: ext"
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
    net.http.client.verify; assert_eq 0 $? "$HTTP_ERROR"; assert_eq 0 "$HTTP_UNVERIFIED"
}
test_wrong_ca() {
    only_pure || return 0
    ka_ready || return 0
    get -C other.pem "https://localhost:$HTTPS_PORT/"; assert_eq 0 $? "the response comes first"
    net.http.client.verify; assert_eq 1 $?; assert_contains "$HTTP_ERROR" 'certificate check failed'
}

# ---- performance ------------------------------------------------------------

test_perf() { assert_perf 250 200 'net.http.client.verify'; }   # nothing pending: the empty loop
