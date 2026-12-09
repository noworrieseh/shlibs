# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: net.tls.open
# import: net.tls.verify
# import: net.tls.close
. "$TEST_ROOT/test/unit/net/tls/_helpers.sh"

teardown() { net.tls.close; servers_stop; }

test_without_a_session() {
    skip_on ksh 'the shell TLS engine does not run in ksh93 yet (net.tls.available)' && return 0
    net.tls.close
    net.tls.verify; assert_eq 1 $?; assert_eq 'the shell TLS engine needs a CA bundle or insecure mode' "$TLS_ERROR"
}
test_verified_and_cached() {
only_pure || return 0
ka_ready || { skip_on "$TEST_SHELL" "openssl and python3 are needed for the test server" && return 0; }
net.tls.open 127.0.0.1 "$HTTPS_PORT" localhost ca.pem 0 || { fail "$TLS_ERROR"; return; }
net.tls.verify; assert_eq 0 $? "$TLS_ERROR"
assert_rc 0 'net.tls.verify' "a second call is free"
}
test_in_a_subshell() {
only_pure || return 0
ka_ready || return 0
net.tls.open 127.0.0.1 "$HTTPS_PORT" localhost other.pem 0 || { fail "$TLS_ERROR"; return; }
( net.tls.verify; printf '%s|%s' "$?" "$TLS_ERROR" >v ) &
wait $!
assert_match '^1\|.+' "$(cat v)" "an unrelated CA: refused, with a reason"
}
test_signature_only() {
only_pure || return 0
ka_ready || return 0
net.tls.open 127.0.0.1 "$HTTPS_PORT" localhost ca.pem 0 || { fail "$TLS_ERROR"; return; }
# -s with no full check before it in this process: it must find the leaf's key itself
net.tls.verify -s; assert_eq 0 $? "$TLS_ERROR"
}
test_insecure() {
only_pure || return 0
ka_ready || return 0
net.tls.open 127.0.0.1 "$HTTPS_PORT" localhost '' 1 || { fail "$TLS_ERROR"; return; }
assert_rc 0 'net.tls.verify'
}

test_p384_leaf() {
# a P-384 key signs with ecdsa_secp384r1_sha384 (scheme 1283), whose signed content still holds the
# SHA-256 transcript hash (the cipher suite's): before that was fixed, every P-384 server failed here
only_pure || return 0
have_openssl && net_have_python || return 0
make_certs && make_more_certs && https_server leaf384.pem leaf384.key || { [ -n "${__T_SKIP:-}" ] || fail "no test server"; return; }
net.tls.open 127.0.0.1 "$HTTPS_PORT" localhost ca.pem 0 || { fail "$TLS_ERROR"; return; }
assert_eq 1283 "$__TLS_S_CVSCHEME" "the server's signature scheme"
net.tls.verify; assert_eq 0 $? "$TLS_ERROR"
}
test_rsa_chain() {
# RSA all the way: a sha256WithRSAEncryption chain (crypto.sig.rsa_pkcs1) and rsa_pss_rsae_sha256 (2052)
only_pure || return 0
have_openssl && net_have_python || return 0
make_certs && make_more_certs && https_server rsaleaf.pem rsaleaf.key || { [ -n "${__T_SKIP:-}" ] || fail "no test server"; return; }
net.tls.open 127.0.0.1 "$HTTPS_PORT" localhost rsaca.pem 0 || { fail "$TLS_ERROR"; return; }
assert_eq 2052 "$__TLS_S_CVSCHEME" "the server's signature scheme"
net.tls.verify; assert_eq 0 $? "$TLS_ERROR"
}

# ---- performance ------------------------------------------------------------

test_perf() {
only_pure || return 0
ka_ready || return 0
net.tls.open 127.0.0.1 "$HTTPS_PORT" localhost ca.pem 0 || { fail "$TLS_ERROR"; return; }
    # the CertificateVerify signature alone (-s: the chain was checked before) and parsing the leaf:
    # one P-256 signature, about 0.35 s (the 18 ms measured before was -s failing without the key)
_budget=2500000
case $TEST_SHELL in
    sh) _budget=10000000 ;;  # sh: portable signature checks and proxy arrays; about 3.9 s
esac
assert_perf "$_budget" 1 '__TLS_S_VERIFIED=0; net.tls.verify -s'
}