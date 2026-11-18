# import: crypto.x509.pem_read
# import: data.array
. "$TEST_ROOT/test/support/certs.sh"
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

small_pem() {
    printf -- '-----BEGIN CERTIFICATE-----\nQUJD\n-----END CERTIFICATE-----\n-----BEGIN CERTIFICATE-----\nQUJDRA==\n-----END CERTIFICATE-----\n-----BEGIN CERTIFICATE-----\nQUJDREVGR0hJSktM\nTU5PUFE=\n-----END CERTIFICATE-----\n' >small.pem
}

test_blocks() {
    only_pure || return 0
    small_pem
    crypto.x509.pem_read small.pem X; assert_eq 0 $? "$X509_ERROR"
    local s
    data.array.join X ' ' s
    assert_eq "414243 41424344 4142434445464748494a4b4c4d4e4f5051" "$s"
}
test_invalid() {
    only_pure || return 0
    printf -- '-----BEGIN CERTIFICATE-----\nQU=DQUJD\n-----END CERTIFICATE-----\n' >bad.pem
    crypto.x509.pem_read bad.pem X; assert_eq 1 $?
    assert_eq 'no valid PEM certificates in bad.pem' "$X509_ERROR"
    printf 'nothing here\n' >none.pem
    assert_rc 1 'crypto.x509.pem_read none.pem X'
    crypto.x509.pem_read nope.pem X; assert_eq 1 $?
    assert_eq 'cannot read nope.pem' "$X509_ERROR"
}
test_bad_arguments() {
    only_pure || return 0
    assert_rc 2 'crypto.x509.pem_read small.pem'
    assert_rc 2 "crypto.x509.pem_read small.pem 'a b'"
}
# internal: the three base64 "needles" of a byte string; one of them is in the base64 of anything
# containing it (how a CA bundle is searched without decoding it)
test_needles() {
    only_pure || return 0
    local -a B N
    local n0 n1 n2
    xh 4445464748494a B
    __crypto_x509_b64_needles B N
    # an internal function: in sh it writes a native array, which data.array.* there reads as a proxy
    [ "$TEST_SHELL" != sh ] || __crypto_na_out N N
    data.array.get N 0 n0; data.array.get N 1 n1; data.array.get N 2 n2
    assert_nonempty "$n0$n1$n2"
    case QUJDREVGR0hJSktMTU5PUFE= in *"$n0"*|*"$n1"*|*"$n2"*) : ;; *) fail "no needle found" ;; esac
}

# ---- performance ------------------------------------------------------------

test_perf() {
    only_pure || return 0
    have_openssl || return 0
    make_certs
    # one certificate: about 2.5 ms in bash 5, 2 ms in zsh, 8 ms in bash 3.2 and sh
    case $TEST_SHELL in
        bash|zsh) assert_perf 10000 20 'crypto.x509.pem_read leaf.pem X' ;;
        *) assert_perf 50000 20 'crypto.x509.pem_read leaf.pem X' ;;
    esac
}
