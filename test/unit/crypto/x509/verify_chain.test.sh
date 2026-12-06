# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: crypto.x509.verify_chain
# import: crypto.x509.pem_read
# import: data.map
# import: data.array
. "$TEST_ROOT/test/support/certs.sh"
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

setup() { have_openssl && make_certs; }

test_chain_and_leafmap() {
    data.array.global C
    only_pure || return 0
    have_openssl || { skip_on "$TEST_SHELL" "openssl is needed to make test certificates" && return 0; }
    crypto.x509.pem_read leaf.pem C || { fail "$X509_ERROR"; return; }
    data.map.global L
    crypto.x509.verify_chain localhost ca.pem C L; assert_eq 0 $? "$X509_ERROR"
    data.map.get L key_curve v; assert_eq p256 "$v"
    data.map.get L dns v; assert_eq localhost "$v"
    crypto.x509.verify_chain localhost ca.pem C; assert_eq 0 $? "without a map"
}
test_wrong_host() {
    data.array.global C
    only_pure || return 0
    have_openssl || return 0
    crypto.x509.pem_read leaf.pem C
    crypto.x509.verify_chain www.example.com ca.pem C; assert_eq 1 $?
    assert_eq 'certificate hostname does not match' "$X509_ERROR"
}
test_issuer_order() {
    data.array.global C
    # the issuers after the leaf may come in any order, with unrelated certificates among them
    only_pure || return 0
    have_openssl || return 0
    cat leaf.pem other.pem ca.pem >chain.pem
    crypto.x509.pem_read chain.pem C
    crypto.x509.verify_chain localhost ca.pem C; assert_eq 0 $? "$X509_ERROR"
}
test_empty_chain() {
    only_pure || return 0
    have_openssl || return 0
    data.array.global E 2>/dev/null || data.array.clear E
    crypto.x509.verify_chain localhost ca.pem E; assert_eq 1 $?
    assert_eq 'no certificates in the chain' "$X509_ERROR"
}
test_bad_arguments() {
    only_pure || return 0
    C=00
    assert_rc 2 'crypto.x509.verify_chain localhost ca.pem'
    assert_rc 2 "crypto.x509.verify_chain localhost ca.pem 'a b'"
    assert_rc 2 'crypto.x509.verify_chain localhost ca.pem C NOTAMAP'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.global C
    only_pure || return 0
    have_openssl || return 0
    crypto.x509.pem_read leaf.pem C
    # as crypto.x509.verify, without reading the chain file: 0.36 s in bash 5, 0.59 s in sh
    assert_perf 2500000 1 'crypto.x509.verify_chain localhost ca.pem C'
}
