# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: crypto.x509.parse
# import: crypto.x509.pem_read
# import: data.map
# import: data.array
# import: data.bytes.fromhex
. "$TEST_ROOT/test/support/certs.sh"
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

setup() { have_openssl && make_certs; }

# __pt_load FILE MAP   the first certificate of FILE, parsed into a new map MAP
__pt_load() {
    data.array.isarray __PT_C || data.array.global __PT_C; data.array.isarray __PT_D || data.array.global __PT_D
    local __pt_hex
    crypto.x509.pem_read "$1" __PT_C || return
    data.array.get __PT_C 0 __pt_hex
    data.bytes.fromhex "$__pt_hex" __PT_D || return
    data.map.global "$2" 2>/dev/null || data.map.clear "$2"
    crypto.x509.parse __PT_D "$2"
}
__pt_is() { local __pt_v; data.map.get "$1" "$2" __pt_v; assert_eq "$3" "$__pt_v" "$2"; }

test_leaf() {
    only_pure || return 0
    have_openssl || { skip_on "$TEST_SHELL" "openssl is needed to make test certificates" && return 0; }
    __pt_load leaf.pem M; assert_eq 0 $? "$X509_ERROR"
    __pt_is M key_type ec; __pt_is M key_curve p256; __pt_is M key_alg 1.2.840.10045.2.1
    __pt_is M sig_alg 1.2.840.10045.4.3.2
    __pt_is M dns localhost; __pt_is M ip 7f000001; __pt_is M san 1
    __pt_is M ca 0; __pt_is M key_usage 1; __pt_is M digital_signature 1; __pt_is M key_cert_sign 0
    __pt_is M eku 1; __pt_is M server_auth 1; __pt_is M rsa_n ''
    local b a x y s
    data.map.get M not_before b; data.map.get M not_after a
    assert_eq 86400 "$((a - b))" "valid for one day"
    data.map.get M ec_x x; data.map.get M ec_y y
    assert_eq "64 64" "${#x} ${#y}" "point coordinates"
    data.map.get M serial s
    assert_eq "$(openssl x509 -in leaf.pem -noout -serial | sed 's/serial=//' | tr A-F a-f)" "${s#00}"
}
test_issuer_links_to_ca() {
    only_pure || return 0
    have_openssl || return 0
    __pt_load leaf.pem M; __pt_load ca.pem K
    local i s
    data.map.get M issuer i; data.map.get K subject s
    assert_eq "$s" "$i"
    __pt_is K ca 1; __pt_is K key_cert_sign 1; __pt_is K san 0
}
test_rsa_and_p384() {
    only_pure || return 0
    have_openssl || return 0
    make_more_certs || { fail "openssl"; return; }
    __pt_load rsaleaf.pem M; assert_eq 0 $? "$X509_ERROR"
    __pt_is M key_type rsa; __pt_is M rsa_e 010001; __pt_is M key_curve ''
    __pt_is M sig_alg 1.2.840.113549.1.1.11
    local n; data.map.get M rsa_n n; assert_eq 512 "${#n}" "2048-bit modulus, no leading zero byte"
    __pt_load rsaleaf384.pem M; assert_eq 0 $? "$X509_ERROR"
    __pt_is M sig_alg 1.2.840.113549.1.1.12
    __pt_load leaf384.pem M; assert_eq 0 $? "$X509_ERROR"
    __pt_is M key_curve p384
    local x; data.map.get M ec_x x; assert_eq 96 "${#x}"
}
test_not_a_certificate() {
    only_pure || return 0
    data.map.global M
    h 0102 D
    crypto.x509.parse D M; assert_eq 1 $?
    assert_nonempty "$X509_ERROR"
}
test_bad_arguments() {
    only_pure || return 0
    h 0102 D
    assert_rc 2 'crypto.x509.parse D'
    assert_rc 2 'crypto.x509.parse D NOTAMAP'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    only_pure || return 0
    have_openssl || return 0
    __pt_load leaf.pem M || return
    # parsing alone, no signature: about 9 ms in bash 5 and zsh, 18 ms in bash 3.2, 109 ms in sh
    # (dash has no native arrays or fast string slicing; every byte goes through data.array.*)
    case $TEST_SHELL in
        bash|zsh) assert_perf 50000 5 'crypto.x509.parse __PT_D M' ;;
        dash) assert_perf 500000 5 'crypto.x509.parse __PT_D M' ;;
        *) assert_perf 100000 5 'crypto.x509.parse __PT_D M' ;;
    esac
}
