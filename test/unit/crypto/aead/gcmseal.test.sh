# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: crypto.aead.gcmseal
# import: data.bytes.fromhex
# import: data.bytes.tohex
# import: data.array
# import: str.words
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
test_independent_vector_with_aad_and_a_short_last_block() {
    data.array.local C T
    only_pure || return 0
    # 100 bytes of data and 37 of additional data: both end in a short block.  The values are from Python's
    # cryptography package, an AES-GCM that shares no code with this one.
    h 05162738495a6b7c8d9eafc0d1e2f304 K; h 0b2845627f9cb9d6f3102d4a IV
    h 0104070a0d101316191c1f2225282b2e3134373a3d404346494c4f5255585b5e6164676a6d A
    h 030a11181f262d343b424950575e656c737a81888f969da4abb2b9c0c7ced5dce3eaf1f8ff060d141b222930373e454c535a61686f767d848b9299a0a7aeb5bcc3cad1d8dfe6edf4fb020910171e252c333a41484f565d646b727980878e959ca3aab1b8 P
    crypto.aead.gcmseal K IV A P C T
    assert_eq dbeedcada72447b5462172526bb6e570bcca14d4cfcedf422d8e47e0a0b1909f976fbd41a7ee88b8aee4fe1d413636bcca63821d2dc20e7566cb677c0d715127e4613d532a96c42ba7ead542b309865950ff507baa7f548902f3107a57d518cc8272556c "$(hx C)"
    assert_eq 9698e01171d3c6da19c1b595a95721b2 "$(hx T)"
}
test_a_long_message() {
    data.array.local P C T S
    only_pure || return 0
    # 4096 bytes, 256 blocks: the tag depends on every block, so a mistake in any of them changes it; the
    # first and last bytes of the ciphertext are checked too (same source as above)
    h 05162738495a6b7c8d9eafc0d1e2f304 K; h 0b2845627f9cb9d6f3102d4a IV; h 0104070a0d A
    pat P 4096 7 3
    crypto.aead.gcmseal K IV A P C T
    data.array.length C n; assert_eq 4096 "$n"
    data.array.slice C 0 32 S; assert_eq dbeedcada72447b5462172526bb6e570bcca14d4cfcedf422d8e47e0a0b1909f "$(hx S)"
    data.array.slice C 4076 20 S; assert_eq b417b6623bd77b3d6dd4e3fa794c8e920f51184e "$(hx S)"
    assert_eq fc2811a395527ead5e380b83f7224290 "$(hx T)"
}

# ---- the list engine ----------------------------------------------------------------------------
# __crypto_aead_gcm_run OPEN KEY IV AAD IN TAG works on space-separated lists of byte values and leaves its
# answer in __GCM_OUTW (and __GCM_TAGW when sealing).  net.tls decrypts its records with it (no array is
# alive while it runs, which matters under dash: see lib/crypto/DESIGN.md).  It is in the default gcmseal,
# the one dash and ksh use; the bash and zsh files have no such function.
_no_engine() { skip_on "bash bash3 zsh" "the list engine is only in the default gcmseal (dash and ksh)"; }

test_the_list_engine_seals_the_nist_vector() {
    _no_engine && return 0
    __crypto_aead_gcm_run 0 "0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0" "0 0 0 0 0 0 0 0 0 0 0 0" "" "0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0" ""
    assert_eq 0 $?
    assert_eq "3 136 218 206 96 182 163 146 243 40 194 185 113 178 254 120" "$__GCM_OUTW" "ciphertext"
    assert_eq "171 110 71 212 44 236 19 189 245 58 103 178 18 87 189 223" "$__GCM_TAGW" "tag"
}
test_the_list_engine_with_no_data_has_no_output() {
    _no_engine && return 0
    __crypto_aead_gcm_run 0 "0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0" "0 0 0 0 0 0 0 0 0 0 0 0" "" "0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0" ""
    __crypto_aead_gcm_run 0 "0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0" "0 0 0 0 0 0 0 0 0 0 0 0" "" "" ""
    assert_eq 0 $?
    assert_eq "" "$__GCM_OUTW" "the output of the call before is not left behind"
    assert_eq "88 226 252 206 250 126 48 97 54 127 29 87 164 231 69 90" "$__GCM_TAGW"
}
test_the_list_engine_matches_an_independent_implementation() {
    _no_engine && return 0
    # 55 bytes of data (three blocks and a short one) with 20 bytes of additional data, from Python's cryptography
    __crypto_aead_gcm_run 0 "0 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15" "100 101 102 103 104 105 106 107 108 109 110 111" \
        "0 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19" \
        "1 6 11 16 21 26 31 36 41 46 51 56 61 66 71 76 81 86 91 96 101 106 111 116 121 126 131 136 141 146 151 156 161 166 171 176 181 186 191 196 201 206 211 216 221 226 231 236 241 246 251 0 5 10 15" ""
    assert_eq 0 $?
    assert_eq "27 100 69 181 206 24 167 222 178 16 100 40 187 136 108 160 97 222 35 159 247 195 178 46 141 17 50 31 49 96 96 111 27 90 249 148 62 162 152 85 67 150 244 158 80 96 163 235 42 107 230 115 152 12 78" "$__GCM_OUTW"
    assert_eq "187 217 157 190 73 181 6 113 32 79 101 97 76 60 46 79" "$__GCM_TAGW"
}
test_the_list_engine_opens_and_refuses() {
    _no_engine && return 0
    _k="0 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15"; _iv="100 101 102 103 104 105 106 107 108 109 110 111"
    _a="0 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19"
    _ct="27 100 69 181 206 24 167 222 178 16 100 40 187 136 108 160 97 222 35 159 247 195 178 46 141 17 50 31 49 96 96 111 27 90 249 148 62 162 152 85 67 150 244 158 80 96 163 235 42 107 230 115 152 12 78"
    _pt="1 6 11 16 21 26 31 36 41 46 51 56 61 66 71 76 81 86 91 96 101 106 111 116 121 126 131 136 141 146 151 156 161 166 171 176 181 186 191 196 201 206 211 216 221 226 231 236 241 246 251 0 5 10 15"
    __crypto_aead_gcm_run 1 "$_k" "$_iv" "$_a" "$_ct" "187 217 157 190 73 181 6 113 32 79 101 97 76 60 46 79"
    assert_eq 0 $? "a good tag"
    assert_eq "$_pt" "$__GCM_OUTW"
    __crypto_aead_gcm_run 1 "$_k" "$_iv" "$_a" "$_ct" "187 217 157 190 73 181 6 113 32 79 101 97 76 60 46 78"
    assert_eq 1 $? "the last tag byte changed"
    assert_eq "$_pt" "$__GCM_OUTW" "the output is still produced, as in the array form"
    __crypto_aead_gcm_run 1 "$_k" "$_iv" "$_a" "27 100 69 181 206 24 167 222 178 16 100 40 187 136 108 160 97 222 35 159 247 195 178 46 141 17 50 31 49 96 96 111 27 90 249 148 62 162 152 85 67 150 244 158 80 96 163 235 42 107 230 115 152 12 79" "187 217 157 190 73 181 6 113 32 79 101 97 76 60 46 79"
    assert_eq 1 $? "the last ciphertext byte changed"
}
test_the_list_engine_refuses_lists_of_the_wrong_length() {
    _no_engine && return 0
    _k="0 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15"; _iv="0 0 0 0 0 0 0 0 0 0 0 0"; _t="0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0"
    __crypto_aead_gcm_run 0 "0 1 2 3 4 5 6 7 8 9 10 11 12 13 14" "$_iv" "" "" ""; assert_eq 2 $? "a 15-byte key"
    __crypto_aead_gcm_run 0 "$_k" "0 0 0 0 0 0 0 0 0 0 0" "" "" ""; assert_eq 2 $? "an 11-byte IV"
    __crypto_aead_gcm_run 1 "$_k" "$_iv" "" "" "0 0 0 0 0 0 0 0 0 0 0 0 0 0 0"; assert_eq 2 $? "a 15-byte tag"
    __crypto_aead_gcm_run 0 "$_k" "$_iv" ""; assert_eq 2 $? "too few arguments"
}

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
    # dash has no 64-bit words or comma expressions: GHASH is Shoup's 4-bit method on 32-bit words (no eval)
    # and each AES round is one eval, about 9 ms for this one-block call in dash and 7 ms in ksh (measured
    # here) against ~2 ms in the .bash/.zsh files.
    case $TEST_SHELL in
        dash|ksh) assert_perf 30000 2 "crypto.aead.gcmseal K IV A P C T" ;;
        *)  assert_perf 15000 2 "crypto.aead.gcmseal K IV A P C T" ;;
    esac
}

# 4 KB at once: the cost has to stay in proportion to the size (about 1.4 s in dash and 0.45 s in ksh on a busy
# host; over 2.5 s in dash with the old engine).  It once grew
# faster than the size, because the message and its ciphertext were arrays and each array element is a variable
# under dash, which slows every other variable access (lib/crypto/DESIGN.md).
test_perf_long_message() {
    data.array.local P C T
    only_pure || return 0
    h 05162738495a6b7c8d9eafc0d1e2f304 K; h 0b2845627f9cb9d6f3102d4a IV; h 0104070a0d A
    pat P 4096 7 3
    case $TEST_SHELL in
        dash|ksh) assert_perf 2500000 1 "crypto.aead.gcmseal K IV A P C T" ;;
        *)  assert_perf 1500000 1 "crypto.aead.gcmseal K IV A P C T" ;;
    esac
}
