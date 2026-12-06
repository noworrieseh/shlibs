# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: crypto.cipher.aes
# import: data.bytes.fromhex
# import: data.bytes.tohex
# import: data.array
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

test_fips197() {
    data.array.local O P
    only_pure || { assert_rc 2 "crypto.cipher.aes K P O 2>/dev/null"; return 0; }
    h 000102030405060708090a0b0c0d0e0f K; h 00112233445566778899aabbccddeeff P
    crypto.cipher.aes K P O; assert_eq 69c4e0d86a7b0430d8cdb78070b4c55a "$(hx O)"
    # SP 800-38A F.1.1 (ECB-AES128), first block; OUT may be the input block
    h 2b7e151628aed2a6abf7158809cf4f3c K; h 6bc1bee22e409f96e93d7e117393172a P
    crypto.cipher.aes K P P; assert_eq 3ad77bb40d7a3660a89ecaf32466ef97 "$(hx P)"
}
test_bad_arguments() { only_pure || return 0; assert_rc 2 "crypto.cipher.aes K P"; }
test_xtime() {
    only_pure || return 0
    assert_eq 0 "$(__crypto_cipher_aes_xtime 0)"; assert_eq 2 "$(__crypto_cipher_aes_xtime 1)"
    assert_eq 27 "$(__crypto_cipher_aes_xtime 128)"; assert_eq 229 "$(__crypto_cipher_aes_xtime 255)"
}

# ---- performance ------------------------------------------------------------
# crypto.aead.gcmseal imported after crypto.cipher.aes must leave AES working (and GCM too): the
# portable default of gcmseal once defined its own __crypto_cipher_aes_init, which replaced this
# module's in bash 3.2 to 4.2 and made both give wrong results with status 0.
test_with_gcmseal_imported_after() {
    data.array.local O A C T
    only_pure || return 0
    shlibs.import crypto.aead.gcmseal
    h 000102030405060708090a0b0c0d0e0f K; h 00112233445566778899aabbccddeeff P
    __crypto_cipher_aes K P O; assert_eq 69c4e0d86a7b0430d8cdb78070b4c55a "$(hx O)" "aes"
    h 00000000000000000000000000000000 K; h 000000000000000000000000 IV; h 00000000000000000000000000000000 P
    __crypto_aead_gcmseal K IV A P C T
    assert_eq 0388dace60b6a392f328c2b971b2fe78 "$(hx C)" "gcm ciphertext"
    assert_eq ab6e47d42cec13bdf53a67b21257bddf "$(hx T)" "gcm tag"
}

test_perf() {
    data.array.global O
    only_pure || return 0
    h 000102030405060708090a0b0c0d0e0f K; h 00112233445566778899aabbccddeeff P
    assert_perf 5000 5 "crypto.cipher.aes K P O"   # key schedule + one block (~0.7 ms)
}
