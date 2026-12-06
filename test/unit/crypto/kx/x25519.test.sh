# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: crypto.kx.x25519
# import: data.bytes.fromhex
# import: data.bytes.tohex
# import: data.array
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

test_rfc7748_vector() {
    data.array.global O
    only_pure || { assert_rc 2 "crypto.kx.x25519 S U O 2>/dev/null"; return 0; }
    h a546e36bf0527c9d3b16154b82465edd62144c0ac1fc5a18506a2244ba449ac4 S
    h e6db6867583030db3594c1a424b15f7c726624ec26b3353b10a903a6d0ab1c4c U
    crypto.kx.x25519 S U O; assert_eq c3da55379de9c6908e94ea4df28d084f32eccf03491c71f754b4075577a28552 "$(hx O)"
    # second RFC 7748 vector: its U has the top bit set, which must be ignored
    h 4b66e9d4d1b4673c5ad22691957d6af5c11b6421e0ea01d42ca4169e7918ba0d S
    h e5210f12786811d3f4b7959d0538ae2c31dbe7106fc03c3efc4cd549c715a493 U
    crypto.kx.x25519 S U O; assert_eq 95cbde9476e8907d7aade45cb4b873f88b595a68799fa152e6f8f7647aac7957 "$(hx O)"
}
test_rfc7748_iterated() {
    data.array.local R U S
    only_pure || return 0
    # RFC 7748 section 5.2: k = u = 9; repeat (k, u) = (X25519(k, u), k).  After 1 and after 10 rounds
    # (the RFC also lists 1000 rounds: 684cf59b...2c51, checked by hand, too slow for here)
    h 0900000000000000000000000000000000000000000000000000000000000000 S
    h 0900000000000000000000000000000000000000000000000000000000000000 U
    crypto.kx.x25519 S U R; assert_eq 422c8e7a6227d7bca1350b3e2bb7279f7897b87bb6854b783c60e80311ae3079 "$(hx R)"
    _i=1
    while [ "$_i" -lt 10 ]; do
        data.array.slice S 0 '' U     # replace U with S, then S with R (all three are declared above)
        data.array.slice R 0 '' S
        crypto.kx.x25519 S U R
        _i=$((_i + 1))
    done
    assert_eq 7b96f292a115e83e78560105869c00b0f4fb2cd10e385b8c64bf047b0c0e1113 "$(hx R)"
}
test_unreduced_and_edge_points() {
    data.array.local O S
    only_pure || return 0
    # U = 2^255 - 19 + 9 (not reduced: it means 9), U = 0 (a point of small order: the result is 0),
    # and the output written over the scalar
    h 77076d0a7318a57d3c16c17251b26645df4c2f87ebc0992ab177fba51db92c2a S
    h f6ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7f U
    crypto.kx.x25519 S U O; assert_eq 8520f0098930a754748b7ddcb43ef75a0dbf3a0d26381af4eba4a98eaa9b4e6a "$(hx O)"
    h 0000000000000000000000000000000000000000000000000000000000000000 U
    crypto.kx.x25519 S U O; assert_eq 0000000000000000000000000000000000000000000000000000000000000000 "$(hx O)"
    h 0900000000000000000000000000000000000000000000000000000000000000 U
    crypto.kx.x25519 S U S; assert_eq 8520f0098930a754748b7ddcb43ef75a0dbf3a0d26381af4eba4a98eaa9b4e6a "$(hx S)"
}
test_bad_arguments() { only_pure || return 0; assert_rc 2 "crypto.kx.x25519 S U"; }
test_shared_secret() {
    data.array.local AP BP S1 S2
    only_pure || return 0
    h 77076d0a7318a57d3c16c17251b26645df4c2f87ebc0992ab177fba51db92c2a A
    h 5dab087e624a8a4b79e17f8b83800ee66f3bb1292618b6fd1c2f8b27ff88e0eb B
    h 0900000000000000000000000000000000000000000000000000000000000000 G
    crypto.kx.x25519 A G AP; assert_eq 8520f0098930a754748b7ddcb43ef75a0dbf3a0d26381af4eba4a98eaa9b4e6a "$(hx AP)"
    crypto.kx.x25519 B G BP
    crypto.kx.x25519 A BP S1; crypto.kx.x25519 B AP S2
    assert_eq 4a5d9d5ba4ce2de1728e3bf480350f25e07e21c947d19e3376f09b3c1e161742 "$(hx S1)"
    assert_eq "$(hx S1)" "$(hx S2)"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.global O
    only_pure || return 0
    h 77076d0a7318a57d3c16c17251b26645df4c2f87ebc0992ab177fba51db92c2a A
    h 0900000000000000000000000000000000000000000000000000000000000000 G
    assert_perf 1500000 2 "crypto.kx.x25519 A G O"   # 255 ladder steps, one arithmetic command each (~0.15 s)
}
