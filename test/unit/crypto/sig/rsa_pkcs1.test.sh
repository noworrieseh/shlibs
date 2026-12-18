# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: crypto.sig.rsa_pkcs1
# import: data.bytes.fromhex
# import: data.array
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

# The fixed vectors (test/support/sig_vectors.txt): RSA-2048 and RSA-3072, SHA-256 and SHA-384, valid
# and invalid (signature or digest changed, signature = n, signature = 0, the wrong DigestInfo).
test_vectors() {
    only_pure || return 0
    local kind want a b c d e n=0 rc
    while read -r kind want a b c d e; do
        [ "$kind" = rsa ] && [ "$a" = pkcs1 ] || continue
        h "$b" N; h "$c" E; h "$d" SIG; h "$e" DG
        crypto.sig.rsa_pkcs1 N E SIG DG; rc=$?
        n=$((n + 1))
        assert_eq "$want" "$(( rc == 0 ))" "vector $n"
        [ "$rc" -le 1 ] || fail "vector $n: status $rc"
    done <"$TEST_ROOT/test/support/sig_vectors.txt"
    assert_eq 9 "$n" "number of vectors read"
}
test_bad_arguments() {
    only_pure || return 0
    h 0102030405060708090a0b0c0d0e0f1011121314 D20; h 010001 E; h 03 N
    assert_rc 2 'crypto.sig.rsa_pkcs1 N E E'
    assert_rc 2 'crypto.sig.rsa_pkcs1 N E E D20'          # a 20-byte digest: neither SHA-256 nor SHA-384
    assert_rc 2 "crypto.sig.rsa_pkcs1 N E 'x y' D20"
    h 0000000000000000000000000000000000000000000000000000000000000000 D32
    assert_rc 1 'crypto.sig.rsa_pkcs1 N E E D32'          # a one-byte modulus
}

# ---- performance ------------------------------------------------------------

test_perf() {
    only_pure || return 0
    local kind want a b c d e
    while read -r kind want a b c d e; do
        [ "$kind" = rsa ] && [ "$want" = 1 ] && [ "$a" = pkcs1 ] && break
    done <"$TEST_ROOT/test/support/sig_vectors.txt"
    h "$b" N; h "$c" E; h "$d" SIG; h "$e" DG
    # RSA-2048, e = 65537: about 0.28 s in bash 5, 0.44 s portable (half of it making the expression
    # for the modulus).  Real dash is ~2.2 s: the data.array.* proxy limbs and the compiled expression
    # cost more than bash's native arithmetic, so it gets its own budget.
    local budget=1000000
    [ "$TEST_SHELL" = dash ] && budget=10000000
    [ "$TEST_SHELL" = ksh ] && budget=5000000     # 20-bit limbs (sig/_common.ksh): about 1.6 s
    assert_perf "$budget" 1 'crypto.sig.rsa_pkcs1 N E SIG DG'
}
