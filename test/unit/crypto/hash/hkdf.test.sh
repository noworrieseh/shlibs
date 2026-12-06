# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: crypto.hash.hkdf
# import: str.repeat
# import: data.bytes.fromhex
# import: data.bytes.tohex
# import: data.array
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

test_rfc5869() {
    data.array.global O
    only_pure || { assert_rc 2 "crypto.hash.hkdf S I N 42 O 2>/dev/null"; return 0; }
    str.repeat 0b 22 k; h "$k" IKM; h 000102030405060708090a0b0c S; h f0f1f2f3f4f5f6f7f8f9 INFO
    crypto.hash.hkdf S IKM INFO 42 O
    assert_eq 3cb25f25faacd57a90434f64d0362f2a2d2d0a90cf1a5a4c5db02d56ecc4c5bf34007208d5b887185865 "$(hx O)"
}
test_tls13_expand_label() {
    data.array.global O
    only_pure || return 0
    h 000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f SEC; h 010203 CTX
    __crypto_hash_hkdf_label SEC test CTX O 42
    assert_eq 56143631065f6a1ea9f3cde9d786e07d50188d3e5a817a0d559f22dfd0830c5829011d285dbc73312af7 "$(hx O)"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.global O
    only_pure || return 0
    h 0b0b IKM; h 00 S; h f0 INFO
    assert_perf 90000 3 "crypto.hash.hkdf S IKM INFO 32 O"
}
