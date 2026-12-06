# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: crypto.asn1.der_read
# import: data.bytes.fromhex
# import: data.array
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

test_short_form() {
    h 3003020105 D                                  # SEQUENCE { INTEGER 5 }
    crypto.asn1.der_read D 0 T O L N; assert_eq 0 $?
    assert_eq "48 2 3 5" "$T $O $L $N"
    crypto.asn1.der_read D 2 T O L N; assert_eq 0 $?
    assert_eq "2 4 1 5" "$T $O $L $N"
}
test_long_form() {
    local x= i=0
    while [ "$i" -lt 200 ]; do x=${x}00; i=$((i + 1)); done
    h "0481c8$x" D                                  # OCTET STRING of 200 bytes: one length byte
    crypto.asn1.der_read D 0 T O L N; assert_eq 0 $?
    assert_eq "4 3 200 203" "$T $O $L $N"
    h "048200c8$x" D                                # the same length in two bytes: not DER
    T=keep; crypto.asn1.der_read D 0 T O L N; assert_eq 1 $? "non-minimal length"
    assert_eq keep "$T" "unchanged on failure"
    h "0481$(printf %02x 100)$x" D                  # a short length written in the long form
    assert_rc 1 'crypto.asn1.der_read D 0 T O L N'
}
test_invalid() {
    h 300501 D
    assert_rc 1 'crypto.asn1.der_read D 0 T O L N'   # longer than the array
    h 3000 D
    assert_rc 1 'crypto.asn1.der_read D 2 T O L N'   # past the end
    h 1f0100 D
    assert_rc 1 'crypto.asn1.der_read D 0 T O L N'   # a high tag number
    h 3080 D
    assert_rc 1 'crypto.asn1.der_read D 0 T O L N'   # indefinite length
}
test_bad_arguments() {
    h 3000 D
    assert_rc 2 'crypto.asn1.der_read D 0 T O L'
    assert_rc 2 "crypto.asn1.der_read D 0 'T x' O L N"
    assert_rc 2 'crypto.asn1.der_read D x T O L N'
    assert_rc 2 'crypto.asn1.der_read D -1 T O L N'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    h 30090201050201060201ff D
    # bash 3.2 to 4.2 and sh copy the array in first (__crypto_na_in)
    case $TEST_SHELL in
        bash|zsh) assert_perf 250 500 'crypto.asn1.der_read D 2 T O L N' ;;
        *) assert_perf 1000 500 'crypto.asn1.der_read D 2 T O L N' ;;
    esac
}
