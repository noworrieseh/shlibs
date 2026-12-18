# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: crypto.sig.rsa_pss
# import: data.bytes.fromhex
# import: data.array
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

# The fixed vectors (test/support/sig_vectors.txt): RSA-2048 and RSA-3072, MGF1-SHA-256, salt 32.
test_vectors() {
    only_pure || return 0
    local kind want a b c d e n=0 rc
    while read -r kind want a b c d e; do
        [ "$kind" = rsa ] && [ "$a" = pss ] || continue
        h "$b" N; h "$c" E; h "$d" SIG; h "$e" DG
        crypto.sig.rsa_pss N E SIG DG; rc=$?
        n=$((n + 1))
        assert_eq "$want" "$(( rc == 0 ))" "vector $n"
        [ "$rc" -le 1 ] || fail "vector $n: status $rc"
    done <"$TEST_ROOT/test/support/sig_vectors.txt"
    assert_eq 4 "$n" "number of vectors read"
}
test_bad_arguments() {
    only_pure || return 0
    h 010001 E; h 03 N
    h 000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000 D48
    assert_rc 2 'crypto.sig.rsa_pss N E E'
    assert_rc 2 'crypto.sig.rsa_pss N E E D48'            # only SHA-256 (32 bytes)
}

# ---- performance ------------------------------------------------------------

test_perf() {
    only_pure || return 0
    local kind want a b c d e
    while read -r kind want a b c d e; do
        [ "$kind" = rsa ] && [ "$want" = 1 ] && [ "$a" = pss ] && break
    done <"$TEST_ROOT/test/support/sig_vectors.txt"
    h "$b" N; h "$c" E; h "$d" SIG; h "$e" DG
    # RSA-2048: about 0.34 s in bash 5, 0.49 s portable; ~2.3 s in real dash (data.array.* proxy limbs
    # and a compiled expression), so sh gets its own budget.
    local budget=1000000
    [ "$TEST_SHELL" = dash ] && budget=10000000
    [ "$TEST_SHELL" = ksh ] && budget=5000000     # 20-bit limbs (sig/_common.ksh): about 1.6 s
    assert_perf "$budget" 1 'crypto.sig.rsa_pss N E SIG DG'
}
