# import: crypto.gcmseal
# import: bytes.fromhex
# import: bytes.tohex
# import: array
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

test_empty() {
    only_bash || { assert_rc 2 "crypto.gcmseal K I A P C T 2>/dev/null"; return 0; }
    h 00000000000000000000000000000000 K; h 000000000000000000000000 IV; array.clear A; array.clear P
    crypto.gcmseal K IV A P C T; assert_eq 58e2fccefa7e3061367f1d57a4e7455a "$(hx T)"
}
test_one_block() {
    only_bash || return 0
    h 00000000000000000000000000000000 K; h 000000000000000000000000 IV; array.clear A; h 00000000000000000000000000000000 P
    crypto.gcmseal K IV A P C T
    assert_eq 0388dace60b6a392f328c2b971b2fe78 "$(hx C)"; assert_eq ab6e47d42cec13bdf53a67b21257bddf "$(hx T)"
}
test_aad_and_several_blocks() {
    only_bash || return 0
    h feffe9928665731c6d6a8f9467308308 K; h cafebabefacedbaddecaf888 IV; h feedfacedeadbeeffeedfacedeadbeefabaddad2 A
    h d9313225f88406e5a55909c5aff5269a86a7a9531534f7da2e4c303d8a318a721c3c0c95956809532fcf0e2449a6b525b16aedf5aa0de657ba637b39 P
    crypto.gcmseal K IV A P C T
    assert_eq 42831ec2217774244b7221b784d0d49ce3aa212f2c02a4e035c17e2329aca12e21d514b25466931c7d8f6a5aac84aa051ba30b396a0aac973d58e091 "$(hx C)"
    assert_eq 5bc94fbc3221a5db94fae95ae7121a47 "$(hx T)"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    only_bash || return 0
    h 00000000000000000000000000000000 K; h 000000000000000000000000 IV; array.clear A; h 00000000000000000000000000000000 P
    assert_perf 120000 2 "crypto.gcmseal K IV A P C T"
}
