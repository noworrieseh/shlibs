# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: crypto.asn1.oid_text
# import: data.bytes.fromhex
# import: data.array
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

test_known() {
    h 06092a864886f70d01010b D                      # sha256WithRSAEncryption
    crypto.asn1.oid_text D 2 9 R; assert_eq 0 $?; assert_eq 1.2.840.113549.1.1.11 "$R"
    h 06052b81040022 D                              # secp384r1
    crypto.asn1.oid_text D 2 5 R; assert_eq 1.3.132.0.34 "$R"
    h 0603550403 D                                  # commonName
    crypto.asn1.oid_text D 2 3 R; assert_eq 2.5.4.3 "$R"
}
test_large_first_arcs() {
    h 0603883703 D                                  # 2.999.3: the first sub-identifier takes two bytes
    crypto.asn1.oid_text D 2 3 R; assert_eq 2.999.3 "$R"
}
test_invalid() {
    h 06022a86 D
    R=keep; crypto.asn1.oid_text D 2 2 R; assert_eq 1 $? "last sub-identifier left open"
    assert_eq keep "$R"
    assert_rc 1 'crypto.asn1.oid_text D 2 0 R'      # empty
    assert_rc 1 'crypto.asn1.oid_text D 2 5 R'      # past the end
}
test_bad_arguments() {
    h 0603550403 D
    assert_rc 2 'crypto.asn1.oid_text D 2 3'
    assert_rc 2 'crypto.asn1.oid_text D x 3 R'
    assert_rc 2 "crypto.asn1.oid_text D 2 3 'a b'"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    h 06092a864886f70d01010b D
    # bash 3.2 to 4.2 and sh copy the array in first (__crypto_na_in)
    case $TEST_SHELL in
        bash|zsh) assert_perf 250 500 'crypto.asn1.oid_text D 2 9 R' ;;
        *) assert_perf 1000 500 'crypto.asn1.oid_text D 2 9 R' ;;
    esac
}
