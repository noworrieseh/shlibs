# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: crypto.aead.gcmseal
# import: data.bytes.fromhex
# import: data.bytes.tohex
# import: data.array
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

test_empty() {
    data.array.local A P C T
    only_pure || { assert_rc 2 "crypto.aead.gcmseal K I A P C T 2>/dev/null"; return 0; }
    h 00000000000000000000000000000000 K; h 000000000000000000000000 IV; data.array.clear A; data.array.clear P
    crypto.aead.gcmseal K IV A P C T; assert_eq 58e2fccefa7e3061367f1d57a4e7455a "$(hx T)"
}
test_one_block() {
    data.array.local A C T
    only_pure || return 0
    h 00000000000000000000000000000000 K; h 000000000000000000000000 IV; data.array.clear A; h 00000000000000000000000000000000 P
    crypto.aead.gcmseal K IV A P C T
    assert_eq 0388dace60b6a392f328c2b971b2fe78 "$(hx C)"; assert_eq ab6e47d42cec13bdf53a67b21257bddf "$(hx T)"
}
test_aad_and_several_blocks() {
    data.array.local C T
    only_pure || return 0
    h feffe9928665731c6d6a8f9467308308 K; h cafebabefacedbaddecaf888 IV; h feedfacedeadbeeffeedfacedeadbeefabaddad2 A
    h d9313225f88406e5a55909c5aff5269a86a7a9531534f7da2e4c303d8a318a721c3c0c95956809532fcf0e2449a6b525b16aedf5aa0de657ba637b39 P
    crypto.aead.gcmseal K IV A P C T
    assert_eq 42831ec2217774244b7221b784d0d49ce3aa212f2c02a4e035c17e2329aca12e21d514b25466931c7d8f6a5aac84aa051ba30b396a0aac973d58e091 "$(hx C)"
    assert_eq 5bc94fbc3221a5db94fae95ae7121a47 "$(hx T)"
}
test_short_last_block() {
    data.array.local C T P
    only_pure || return 0
    # 13 bytes of data (a short block) with 20 bytes of additional data, and data-less with AAD only;
    # expected values from an independent AES-GCM implementation
    h ceaf2ff771cc196f44c58c1d7905f1be K; h e67ed750d450a44a8443881b IV; h 4d5b00684c412ab48a31f5ef2a9b0960d5622ee1 A
    h 6a13d3fd509fa19fcf269cef22 P
    crypto.aead.gcmseal K IV A P C T
    assert_eq c769532e096b0d0e4913c86758 "$(hx C)"; assert_eq 17b0cdd302f9e7b49727b75506f0d53b "$(hx T)"
    h 1a294ba3784fd3e57c8b9eaab2a57c1f K; h 28a8fd2f195ac09b775dd692 IV; h 3abe0d5130f82847fb5198df9ebf900e11c76236 A; data.array.clear P
    crypto.aead.gcmseal K IV A P C T
    assert_eq "" "$(hx C)"; assert_eq 833122834979f07877f92b58628f60df "$(hx T)"
}
test_in_place() {
    data.array.local A P T
    only_pure || return 0
    h 00000000000000000000000000000000 K; h 000000000000000000000000 IV; data.array.clear A; h 00000000000000000000000000000000 P
    crypto.aead.gcmseal K IV A P P T
    assert_eq 0388dace60b6a392f328c2b971b2fe78 "$(hx P)"; assert_eq ab6e47d42cec13bdf53a67b21257bddf "$(hx T)"
}
test_bad_arguments() { only_pure || return 0; assert_rc 2 "crypto.aead.gcmseal K IV A P C"; }

# ---- performance ------------------------------------------------------------
# crypto.cipher.aes imported after crypto.aead.gcmseal must leave both working (see
# test_with_gcmseal_imported_after in test/unit/crypto/cipher/aes.test.sh).
test_with_aes_imported_after() {
    data.array.local O A C T
    only_pure || return 0
    shlibs.import crypto.cipher.aes
    h 00000000000000000000000000000000 K; h 000000000000000000000000 IV; h 00000000000000000000000000000000 P
    __crypto_aead_gcmseal K IV A P C T
    assert_eq 0388dace60b6a392f328c2b971b2fe78 "$(hx C)" "gcm ciphertext"
    assert_eq ab6e47d42cec13bdf53a67b21257bddf "$(hx T)" "gcm tag"
    h 000102030405060708090a0b0c0d0e0f K; h 00112233445566778899aabbccddeeff P
    __crypto_cipher_aes K P O; assert_eq 69c4e0d86a7b0430d8cdb78070b4c55a "$(hx O)" "aes"
}

test_perf() {
    data.array.local A C T
    only_pure || return 0
    h 00000000000000000000000000000000 K; h 000000000000000000000000 IV; data.array.clear A; h 00000000000000000000000000000000 P
    # dash has no 64-bit words or comma expressions: GHASH is 128 eval'd bit steps per block, about
    # 24 ms for this one-block call (measured here) against ~2 ms in the .bash/.zsh files.
    case $TEST_SHELL in
        dash|ksh) assert_perf 100000 2 "crypto.aead.gcmseal K IV A P C T" ;;
        *)  assert_perf 15000 2 "crypto.aead.gcmseal K IV A P C T" ;;
    esac
}
