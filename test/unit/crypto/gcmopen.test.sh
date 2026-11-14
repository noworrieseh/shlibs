# import: crypto.gcmopen
# import: crypto.gcmseal
# import: bytes.fromhex
# import: bytes.tohex
# import: array
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

setup() {
    pure_bash || return 0
    h feffe9928665731c6d6a8f9467308308 K; h cafebabefacedbaddecaf888 IV; h feedfacedeadbeef A; h d9313225f88406e5a55909c5aff5269a P
    crypto.gcmseal K IV A P C T
}
test_round_trip() { only_bash || { assert_rc 2 "crypto.gcmopen K I A C T O 2>/dev/null"; return 0; }; crypto.gcmopen K IV A C T O; assert_eq 0 $?; assert_eq "$(hx P)" "$(hx O)"; }
test_bad_tag_or_data() {
    only_bash || return 0
    array.get T 0 t0; array.set T 0 $((t0 ^ 1)); assert_rc 1 "crypto.gcmopen K IV A C T O"
    array.set T 0 "$t0"; array.get C 0 c0; array.set C 0 $((c0 ^ 1)); assert_rc 1 "crypto.gcmopen K IV A C T O"
}

# ---- performance ------------------------------------------------------------

test_perf() { only_bash || return 0; assert_perf 160000 2 "crypto.gcmopen K IV A C T O"; }
