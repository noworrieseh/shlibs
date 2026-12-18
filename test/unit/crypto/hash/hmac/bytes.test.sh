# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: crypto.hash.hmac.bytes
# import: str.repeat
# import: data.bytes.fromhex
# import: data.bytes.tohex
# import: data.array
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

test_rfc4231() {
    data.array.global O
    str.repeat 0b 20 k; h "$k" K; h 4869205468657265 M
    crypto.hash.hmac.bytes K M O; assert_eq b0344c61d8db38535ca8afceaf0bf12b881dc200c9833da726e9376c2e32cff7 "$(hx O)"
}
test_long_key() {
    data.array.local K O
    data.array.repeat K 131 170
    h 54657374205573696e67204c6172676572205468616e20426c6f636b2d53697a65204b6579202d2048617368204b6579204669727374 M
    crypto.hash.hmac.bytes K M O; assert_eq 60e431591ee0b67f0d8a26aacbf5b77f8e0bc6213728c5140546040f0ee37f54 "$(hx O)"
}
test_bad_arguments() { assert_rc 2 "crypto.hash.hmac.bytes K M"; }

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.global O
    h 0b0b K; h 4869 M
    case $TEST_SHELL in
        bash) _budget=25000 ;;     # pure bash: two SHA-256 calls (~4.7 ms)
        zsh) _budget=10000 ;;      # pure zsh (~1.7 ms)
        bash3|dash|ksh) _budget=50000 ;; # bash 3.2 / sh: two SHA-256 calls and array copies (~8 ms)
    esac
    assert_perf "$_budget" 5 "crypto.hash.hmac.bytes K M O"
}
