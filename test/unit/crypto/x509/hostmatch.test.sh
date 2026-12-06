# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: crypto.x509.hostmatch
# import: data.map
# import: data.array
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

setup() {
    data.map.global M 2>/dev/null || data.map.clear M
    data.map.set M dns 'localhost *.example.com'
    data.map.set M ip '7f000001 00000000000000000000000000000001'
    data.map.set M san 1
}

test_dns_names() {
    only_pure || return 0
    assert_rc 0 'crypto.x509.hostmatch M localhost'
    assert_rc 0 'crypto.x509.hostmatch M LocalHost'
    assert_rc 0 'crypto.x509.hostmatch M www.example.com'
    assert_rc 1 'crypto.x509.hostmatch M example.com' "the wildcard needs a label"
    assert_rc 1 'crypto.x509.hostmatch M a.b.example.com' "and only one"
    crypto.x509.hostmatch M other.org; assert_eq 1 $?
    assert_eq 'certificate hostname does not match' "$X509_ERROR"
}
test_ip_addresses() {
    only_pure || return 0
    assert_rc 0 'crypto.x509.hostmatch M 127.0.0.1'
    assert_rc 0 'crypto.x509.hostmatch M ::1'
    assert_rc 0 'crypto.x509.hostmatch M 0:0:0:0:0:0:0:1' "any spelling"
    assert_rc 1 'crypto.x509.hostmatch M 127.0.0.2'
    assert_rc 1 'crypto.x509.hostmatch M ::ffff:127.0.0.1' "an IPv4-mapped address is another address"
    data.map.set M dns '127.0.0.2'
    assert_rc 1 'crypto.x509.hostmatch M 127.0.0.2' "an IP address never matches a DNS name"
}
test_no_subject_alt_name() {
    only_pure || return 0
    data.map.set M san 0; data.map.set M dns ''
    crypto.x509.hostmatch M localhost; assert_eq 1 $?
    assert_eq 'certificate has no subjectAltName' "$X509_ERROR"
}
test_bad_arguments() {
    only_pure || return 0
    assert_rc 2 'crypto.x509.hostmatch M'
    assert_rc 2 'crypto.x509.hostmatch NOTAMAP localhost'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    only_pure || return 0
    # bash 3.2 and sh: the emulated data.map and str.lower's shell code cost about 2.5 times more
    case $TEST_SHELL in
        bash|zsh) assert_perf 1000 100 'crypto.x509.hostmatch M www.example.com' 'DNS'
                  assert_perf 2500 100 'crypto.x509.hostmatch M ::1' 'IP' ;;
        *) assert_perf 2500 100 'crypto.x509.hostmatch M www.example.com' 'DNS'
           assert_perf 2500 100 'crypto.x509.hostmatch M ::1' 'IP' ;;
    esac
}
