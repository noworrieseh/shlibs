# import: crypto.aead.gcmopen
# import: crypto.aead.gcmseal
# import: data.bytes.fromhex
# import: data.bytes.tohex
# import: data.array
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

setup() {
    pure_crypto || return 0
    h feffe9928665731c6d6a8f9467308308 K; h cafebabefacedbaddecaf888 IV; h feedfacedeadbeef A; h d9313225f88406e5a55909c5aff5269a P
    crypto.aead.gcmseal K IV A P C T
}
test_round_trip() { only_pure || { assert_rc 2 "crypto.aead.gcmopen K I A C T O 2>/dev/null"; return 0; }; crypto.aead.gcmopen K IV A C T O; assert_eq 0 $?; assert_eq "$(hx P)" "$(hx O)"; }
test_bad_tag_or_data() {
    only_pure || return 0
    data.array.get T 0 t0; data.array.set T 0 $((t0 ^ 1)); assert_rc 1 "crypto.aead.gcmopen K IV A C T O"
    data.array.set T 0 "$t0"; data.array.get C 0 c0; data.array.set C 0 $((c0 ^ 1)); assert_rc 1 "crypto.aead.gcmopen K IV A C T O"
}
test_short_last_block() {
    only_pure || return 0
    h ceaf2ff771cc196f44c58c1d7905f1be K; h e67ed750d450a44a8443881b IV; h 4d5b00684c412ab48a31f5ef2a9b0960d5622ee1 A
    h c769532e096b0d0e4913c86758 C; h 17b0cdd302f9e7b49727b75506f0d53b T
    crypto.aead.gcmopen K IV A C T O; assert_eq 0 $?; assert_eq 6a13d3fd509fa19fcf269cef22 "$(hx O)"
}

# ---- performance ------------------------------------------------------------

test_perf() { only_pure || return 0; assert_perf 15000 2 "crypto.aead.gcmopen K IV A C T O"; }
