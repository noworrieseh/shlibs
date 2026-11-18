# import: crypto.x509.verify
# import: data.bytes.fromhex
. "$TEST_ROOT/test/support/certs.sh"
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

xh() { # h, plus a native array: the sh default of this module works on native arrays
    h "$1" "$2" || return
    local __xh_n __xh_i __xh_v __xh_s=
    eval "__xh_n=\${${2}__a_n:-}"
    [ -n "$__xh_n" ] || return 0
    for ((__xh_i=0; __xh_i<__xh_n; __xh_i++)); do
        eval "__xh_v=\${${2}__a_$__xh_i}"
        __xh_s="${__xh_s:+$__xh_s }$__xh_v"
    done
    eval "$2=($__xh_s)"
}

setup() { have_openssl && make_certs; }

test_other_shells_report_status_2() { pure_crypto && return 0; assert_rc 2 "crypto.x509.verify localhost ca.pem leaf.pem 2>/dev/null"; }
test_valid_chain() {
    only_pure || return 0
    have_openssl || { skip_on "$TEST_SHELL" "openssl is needed to make test certificates" && return 0; }
    crypto.x509.verify localhost ca.pem leaf.pem; assert_eq 0 $? "$X509_ERROR"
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
    assert_nonempty "$X509_ERROR"
}
test_missing_file() { only_pure || return 0; crypto.x509.verify localhost ca.pem nope.pem; assert_eq 1 $?; assert_eq 'cannot read nope.pem' "$X509_ERROR"; }
test_bad_arguments() { only_pure || return 0; assert_rc 2 "crypto.x509.verify localhost ca.pem"; }

# The signature checks themselves, on fixed vectors (no openssl needed): ECDSA P-256 and P-384
# with SHA-256 and SHA-384 digests, RSA-2048 PKCS#1 v1.5 and PSS; valid and invalid.
test_signature_vectors() {
    only_pure || return 0
    local kind want a b c d e n=0 rc
    local -a QX QY SIG DG N NB E
    while read -r kind want a b c d e; do
        case $kind in
            ec) xh "$a" QX; xh "$b" QY; xh "$c" SIG; xh "$d" DG
                if [ ${#QX[@]} -eq 32 ]; then __crypto_x509_ecdsa_verify_p256_sha256 QX QY SIG DG; else __crypto_x509_ecdsa_verify QX QY SIG DG; fi; rc=$? ;;
            rsa) xh "$b" NB; xh "$c" E; xh "$d" SIG; xh "$e" DG
                __crypto_x509_bn_from_bytes NB N $(( (${#NB[@]} * 8 + 25) / 26 ))
                if [ "$a" = pkcs1 ]; then __crypto_x509_rsa_verify_pkcs1_sha256 N E SIG DG; else __crypto_x509_rsa_verify_pss_sha256 N E SIG DG; fi; rc=$? ;;
            *) continue ;;
        esac
        n=$((n + 1))
        assert_eq "$want" "$(( rc == 0 ))" "vector $n ($kind $a, ${#SIG[@]}-byte signature)"
    done <"$TEST_ROOT/test/support/x509_vectors.txt"
    assert_eq 28 "$n" "number of vectors read"
}
# The fast ECDSA code and the original array code must agree (the array code is the fallback).
test_ecdsa_fast_matches_array_code() {
    only_pure || return 0
    local kind want a b c d e
    local -a QX QY SIG DG
    while read -r kind want a b c d e; do
        [ "$kind" = ec ] || continue
        xh "$a" QX; xh "$b" QY; xh "$c" SIG; xh "$d" DG
        __crypto_x509_ecdsa_fast QX QY SIG DG; assert_eq 0 $? "fast, valid"
        __crypto_x509_ecdsa_verify_p256_sha256_slow QX QY SIG DG; assert_eq 0 $? "array code, valid"
        SIG[10]=$(( SIG[10] ^ 1 ))
        __crypto_x509_ecdsa_fast QX QY SIG DG; assert_eq 1 $? "fast, changed signature"
        break
    done <"$TEST_ROOT/test/support/x509_vectors.txt"
}
test_pem_reading() {
    only_pure || return 0
    local -a X
    printf -- '-----BEGIN CERTIFICATE-----\nQUJD\n-----END CERTIFICATE-----\n-----BEGIN CERTIFICATE-----\nQUJDRA==\n-----END CERTIFICATE-----\n-----BEGIN CERTIFICATE-----\nQUJDREVGR0hJSktM\nTU5PUFE=\n-----END CERTIFICATE-----\n' >small.pem
    __crypto_x509_pem_bundle small.pem X; assert_eq 0 $?
    assert_eq "414243 41424344 4142434445464748494a4b4c4d4e4f5051" "${X[*]}"
    printf -- '-----BEGIN CERTIFICATE-----\nQU=DQUJD\n-----END CERTIFICATE-----\n' >bad.pem
    assert_rc 1 "__crypto_x509_pem_bundle bad.pem X"
    # the three base64 "needles" of a byte string: one of them is in the base64 of anything containing it
    local -a B N
    h 4445464748494a B; __crypto_x509_b64_needles B N
    case QUJDREVGR0hJSktMTU5PUFE= in *"${N[0]}"*|*"${N[1]}"*|*"${N[2]}"*) : ;; *) fail "no needle found" ;; esac
}

# ---- performance ------------------------------------------------------------

test_perf() {
    only_pure || return 0
    have_openssl || return 0
    assert_perf 5000000 1 "crypto.x509.verify localhost ca.pem leaf.pem"   # one P-256 signature: about 0.5 s
}
