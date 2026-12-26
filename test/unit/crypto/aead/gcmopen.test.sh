# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: crypto.aead.gcmopen
# import: crypto.aead.gcmseal
# import: data.bytes.fromhex
# import: data.bytes.tohex
# import: data.array
# import: str.words
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

setup() {
    data.array.global C; data.array.global T
    pure_crypto || return 0
    h feffe9928665731c6d6a8f9467308308 K; h cafebabefacedbaddecaf888 IV; h feedfacedeadbeef A; h d9313225f88406e5a55909c5aff5269a P
    crypto.aead.gcmseal K IV A P C T
}
test_round_trip() { data.array.global O; only_pure || { assert_rc 2 "crypto.aead.gcmopen K I A C T O 2>/dev/null"; return 0; }; crypto.aead.gcmopen K IV A C T O; assert_eq 0 $?; assert_eq "$(hx P)" "$(hx O)"; }
test_bad_tag_or_data() {
    data.array.global O
    only_pure || return 0
    data.array.get T 0 t0; data.array.set T 0 $((t0 ^ 1)); assert_rc 1 "crypto.aead.gcmopen K IV A C T O"
    data.array.set T 0 "$t0"; data.array.get C 0 c0; data.array.set C 0 $((c0 ^ 1)); assert_rc 1 "crypto.aead.gcmopen K IV A C T O"
}
test_short_last_block() {
    data.array.global O
    only_pure || return 0
    h ceaf2ff771cc196f44c58c1d7905f1be K; h e67ed750d450a44a8443881b IV; h 4d5b00684c412ab48a31f5ef2a9b0960d5622ee1 A
    h c769532e096b0d0e4913c86758 C; h 17b0cdd302f9e7b49727b75506f0d53b T
    crypto.aead.gcmopen K IV A C T O; assert_eq 0 $?; assert_eq 6a13d3fd509fa19fcf269cef22 "$(hx O)"
}
test_in_place() {
    only_pure || return 0
    # OUT may be the ciphertext array: all input bytes are read before OUT is written.
    crypto.aead.gcmopen K IV A C T C; assert_eq 0 $?; assert_eq "$(hx P)" "$(hx C)"
}
test_every_length_round_trips() {
    only_pure || return 0
    data.array.global O2; data.array.global C2; data.array.global T2
    # around the block size and a few blocks, so the short last block and the exact multiples are all met
    for _n in 0 1 15 16 17 31 32 33 47 48 49 64 65 100; do
        pat P2 "$_n" 11 7
        crypto.aead.gcmseal K IV A P2 C2 T2
        crypto.aead.gcmopen K IV A C2 T2 O2; assert_eq 0 $? "length $_n"
        assert_eq "$(hx P2)" "$(hx O2)" "length $_n"
    done
}
test_a_changed_input_is_refused() {
    data.array.global O
    only_pure || return 0
    # one bit of each input different, at its first and at its last byte
    for _part in K IV A C T; do
        data.array.length $_part _len
        for _i in 0 $((_len - 1)); do
            data.array.get $_part $_i _v; data.array.set $_part $_i $((_v ^ 128))
            assert_rc 1 "crypto.aead.gcmopen K IV A C T O" "$_part byte $_i changed"
            data.array.set $_part $_i "$_v"
        done
    done
    assert_rc 0 "crypto.aead.gcmopen K IV A C T O" "all restored"
}
test_independent_vector() {
    data.array.global O
    only_pure || return 0
    # 100 bytes of data, 37 of additional data; from Python's cryptography (see gcmseal.test.sh)
    h 05162738495a6b7c8d9eafc0d1e2f304 K; h 0b2845627f9cb9d6f3102d4a IV
    h 0104070a0d101316191c1f2225282b2e3134373a3d404346494c4f5255585b5e6164676a6d A
    h dbeedcada72447b5462172526bb6e570bcca14d4cfcedf422d8e47e0a0b1909f976fbd41a7ee88b8aee4fe1d413636bcca63821d2dc20e7566cb677c0d715127e4613d532a96c42ba7ead542b309865950ff507baa7f548902f3107a57d518cc8272556c C; h 9698e01171d3c6da19c1b595a95721b2 T
    crypto.aead.gcmopen K IV A C T O; assert_eq 0 $?
    assert_eq 030a11181f262d343b424950575e656c737a81888f969da4abb2b9c0c7ced5dce3eaf1f8ff060d141b222930373e454c535a61686f767d848b9299a0a7aeb5bcc3cad1d8dfe6edf4fb020910171e252c333a41484f565d646b727980878e959ca3aab1b8 "$(hx O)"
}
test_a_long_message() {
    data.array.global O; data.array.global L; data.array.global LC; data.array.global LT
    only_pure || return 0
    h 05162738495a6b7c8d9eafc0d1e2f304 K; h 0b2845627f9cb9d6f3102d4a IV; h 0104070a0d A
    pat L 4096 7 3
    crypto.aead.gcmseal K IV A L LC LT
    crypto.aead.gcmopen K IV A LC LT O; assert_eq 0 $?
    assert_eq "$(hx L)" "$(hx O)"
    data.array.get LC 4095 _v; data.array.set LC 4095 $((_v ^ 1))
    assert_rc 1 "crypto.aead.gcmopen K IV A LC LT O" "the last of 4096 ciphertext bytes changed"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.global O
    only_pure || return 0
    # As in gcmseal: about 12 ms per one-block call in dash and 7 ms in ksh (measured here), several times
    # the ~2 ms of the native-array implementations.
    case $TEST_SHELL in
        dash|ksh) assert_perf 30000 2 "crypto.aead.gcmopen K IV A C T O" ;;
        *)  assert_perf 15000 2 "crypto.aead.gcmopen K IV A C T O" ;;
    esac
}
