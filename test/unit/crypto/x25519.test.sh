# import: crypto.x25519
# import: bytes.fromhex
# import: bytes.tohex
# import: array
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

test_rfc7748_vector() {
    only_bash || { assert_rc 2 "crypto.x25519 S U O 2>/dev/null"; return 0; }
    h a546e36bf0527c9d3b16154b82465edd62144c0ac1fc5a18506a2244ba449ac4 S
    h e6db6867583030db3594c1a424b15f7c726624ec26b3353b10a903a6d0ab1c4c U
    crypto.x25519 S U O; assert_eq c3da55379de9c6908e94ea4df28d084f32eccf03491c71f754b4075577a28552 "$(hx O)"
}
test_shared_secret() {
    only_bash || return 0
    h 77076d0a7318a57d3c16c17251b26645df4c2f87ebc0992ab177fba51db92c2a A
    h 5dab087e624a8a4b79e17f8b83800ee66f3bb1292618b6fd1c2f8b27ff88e0eb B
    h 0900000000000000000000000000000000000000000000000000000000000000 G
    crypto.x25519 A G AP; assert_eq 8520f0098930a754748b7ddcb43ef75a0dbf3a0d26381af4eba4a98eaa9b4e6a "$(hx AP)"
    crypto.x25519 B G BP
    crypto.x25519 A BP S1; crypto.x25519 B AP S2
    assert_eq 4a5d9d5ba4ce2de1728e3bf480350f25e07e21c947d19e3376f09b3c1e161742 "$(hx S1)"
    assert_eq "$(hx S1)" "$(hx S2)"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    only_bash || return 0
    h 77076d0a7318a57d3c16c17251b26645df4c2f87ebc0992ab177fba51db92c2a A
    h 0900000000000000000000000000000000000000000000000000000000000000 G
    assert_perf 20000000 1 "crypto.x25519 A G O"   # 255 ladder steps of 16-limb field arithmetic
}
