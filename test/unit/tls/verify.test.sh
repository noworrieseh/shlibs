# import: tls.open
# import: tls.verify
# import: tls.close
. "$TEST_ROOT/test/unit/tls/_helpers.sh"

teardown() { tls.close; servers_stop; }

test_other_shells_report_status_2() { pure_bash && return 0; assert_rc 2 "tls.verify"; }
test_verified_and_cached() {
    only_bash || return 0
    ka_ready || { skip_on bash "openssl and python3 are needed for the test server" && return 0; }
    tls.open 127.0.0.1 "$HTTPS_PORT" localhost ca.pem 0 || { fail "$TLS_ERROR"; return; }
    tls.verify; assert_eq 0 $? "$TLS_ERROR"
    assert_rc 0 'tls.verify' "a second call is free"
}
test_in_a_subshell() {
    only_bash || return 0
    ka_ready || return 0
    tls.open 127.0.0.1 "$HTTPS_PORT" localhost other.pem 0 || { fail "$TLS_ERROR"; return; }
    ( tls.verify; printf '%s|%s' "$?" "$TLS_ERROR" >v ) &
    wait $!
    assert_match '^1\|.+' "$(cat v)" "an unrelated CA: refused, with a reason"
}
test_insecure() {
    only_bash || return 0
    ka_ready || return 0
    tls.open 127.0.0.1 "$HTTPS_PORT" localhost '' 1 || { fail "$TLS_ERROR"; return; }
    assert_rc 0 'tls.verify'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    only_bash || return 0
    ka_ready || return 0
    tls.open 127.0.0.1 "$HTTPS_PORT" localhost ca.pem 0 || { fail "$TLS_ERROR"; return; }
    # the CertificateVerify signature alone (-s: the chain was checked before); one P-256 signature
    assert_perf 100000 1 '__TLS_S_VERIFIED=0; tls.verify -s'   # about 18 ms
}
