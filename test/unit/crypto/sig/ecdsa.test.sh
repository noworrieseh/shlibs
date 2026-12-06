# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: crypto.sig.ecdsa
# import: data.bytes.fromhex
# import: data.array.get
# import: data.array.set
# import: data.array
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

# The fixed vectors (test/support/sig_vectors.txt, made with Python cryptography): P-256 and P-384,
# SHA-256 and SHA-384 digests (longer and shorter than the curve), valid and invalid.
test_vectors() {
    only_pure || return 0
    local kind want a b c d e n=0 rc
    while read -r kind want a b c d e; do
        [ "$kind" = ec ] || continue
        h "$a" QX; h "$b" QY; h "$c" SIG; h "$d" DG
        crypto.sig.ecdsa QX QY SIG DG; rc=$?
        n=$((n + 1))
        assert_eq "$want" "$(( rc == 0 ))" "vector $n"
        [ "$rc" -le 1 ] || fail "vector $n: status $rc"
    done <"$TEST_ROOT/test/support/sig_vectors.txt"
    assert_eq 24 "$n" "number of vectors read"
}
# The fast code and the original array code (its fallback for the exceptional cases of the point
# arithmetic, see sig/DESIGN.md) must agree.  The array code takes about 7.5 s for one P-256 signature
# in bash, so it runs once, on a valid one.
test_fast_matches_array_code() {
    only_pure || return 0
    local kind want a b c d e sig10
    data.array.local QX QY SIG DG
    while read -r kind want a b c d e; do
        [ "$kind" = ec ] || continue
        h "$a" QX; h "$b" QY; h "$c" SIG; h "$d" DG
        __crypto_sig_ecdsa_fast QX QY SIG DG; assert_eq 0 $? "fast, valid"
        __crypto_sig_ecdsa_verify_p256_sha256_slow QX QY SIG DG; assert_eq 0 $? "array code, valid"
        data.array.get SIG 10 sig10
        data.array.set SIG 10 $((sig10 ^ 1))
        __crypto_sig_ecdsa_fast QX QY SIG DG; assert_eq 1 $? "fast, changed signature"
        break
    done <"$TEST_ROOT/test/support/sig_vectors.txt"
}
test_bad_arguments() {
    only_pure || return 0
    h 01 A; h 0102 B
    assert_rc 2 'crypto.sig.ecdsa A A A'
    assert_rc 2 'crypto.sig.ecdsa A A B B'
    assert_rc 2 "crypto.sig.ecdsa 'a b' A B B"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    only_pure || return 0
    local kind want a b c d e
    while read -r kind want a b c d e; do
        [ "$kind" = ec ] && [ "$want" = 1 ] && break
    done <"$TEST_ROOT/test/support/sig_vectors.txt"
    h "$a" QX; h "$b" QY; h "$c" SIG; h "$d" DG
    # one P-256 signature: about 0.45 s in bash 5, 0.58 s in zsh, 0.64 s in bash 3.2
    assert_perf 2500000 1 'crypto.sig.ecdsa QX QY SIG DG'
}
