# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: crypto.x509.verify
# import: data.array
. "$TEST_ROOT/test/support/certs.sh"
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

setup() { have_openssl && make_certs; }

test_valid_chain() {
    only_pure || return 0
    have_openssl || { skip_on "$TEST_SHELL" "openssl is needed to make test certificates" && return 0; }
    crypto.x509.verify localhost ca.pem leaf.pem; assert_eq 0 $? "$X509_ERROR"
}
test_ip_address() {
    only_pure || return 0
    have_openssl || return 0
    crypto.x509.verify 127.0.0.1 ca.pem leaf.pem; assert_eq 0 $? "$X509_ERROR"
    crypto.x509.verify 127.0.0.2 ca.pem leaf.pem; assert_eq 1 $?
    assert_eq 'certificate hostname does not match' "$X509_ERROR"
}
test_wrong_host() {
    only_pure || return 0
    have_openssl || return 0
    crypto.x509.verify example.com ca.pem leaf.pem; assert_eq 1 $?
    assert_eq 'certificate hostname does not match' "$X509_ERROR"
}
test_untrusted_ca() {
    only_pure || return 0
    have_openssl || return 0
    crypto.x509.verify localhost other.pem leaf.pem; assert_eq 1 $?
    assert_eq 'certificate chain does not reach a supplied CA' "$X509_ERROR"
}
test_root_sent_along() {
    # a chain that ends in its own root: the root is its own issuer, which must not loop
    only_pure || return 0
    have_openssl || return 0
    cat leaf.pem ca.pem >chain.pem
    crypto.x509.verify localhost ca.pem chain.pem; assert_eq 0 $? "$X509_ERROR"
}
test_rsa_chains() {
    # sha256WithRSAEncryption and sha384WithRSAEncryption (PKCS#1 v1.5, crypto.sig.rsa_pkcs1)
    only_pure || return 0
    have_openssl || return 0
    make_more_certs || { fail "openssl"; return; }
    crypto.x509.verify localhost rsaca.pem rsaleaf.pem; assert_eq 0 $? "sha256: $X509_ERROR"
    crypto.x509.verify localhost rsaca.pem rsaleaf384.pem; assert_eq 0 $? "sha384: $X509_ERROR"
    crypto.x509.verify localhost ca.pem rsaleaf384.pem; assert_eq 1 $? "another CA"
}
test_missing_file() { only_pure || return 0; crypto.x509.verify localhost ca.pem nope.pem; assert_eq 1 $?; assert_eq 'cannot read nope.pem' "$X509_ERROR"; }
test_bad_arguments() { only_pure || return 0; assert_rc 2 "crypto.x509.verify localhost ca.pem"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    only_pure || return 0
    have_openssl || return 0
    # one P-256 signature (the leaf's), the chain parsed and linked: about 0.34 s in bash 5, 0.44 s
    # in zsh, 0.49 s in bash 3.2 and 0.62 s in sh
    assert_perf 2500000 1 "crypto.x509.verify localhost ca.pem leaf.pem"
}
