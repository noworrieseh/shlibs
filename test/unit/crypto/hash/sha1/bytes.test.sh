# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: crypto.hash.sha1.bytes
# import: data.bytes.fromhex
# import: data.bytes.fromstr
# import: data.bytes.tohex
# import: data.array
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

# FIPS 180-4 / RFC 3174 vectors, plus the one everyone knows.
test_vectors() {
    data.array.local O I
    for pair in \
        ':da39a3ee5e6b4b0d3255bfef95601890afd80709' \
        'abc:a9993e364706816aba3e25717850c26c9cd0d89d' \
        'abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq:84983e441c3bd26ebaae4aa1f95129e5e54670f1' \
        'The quick brown fox jumps over the lazy dog:2fd4e1c67a2d28fced849ee1bb76e7391b93eb12'; do
        data.bytes.fromstr "${pair%%:*}" I
        crypto.hash.sha1.bytes I O
        assert_eq "${pair#*:}" "$(hx O)" "vector: ${pair%%:*}"
    done
    data.array.clear I; crypto.hash.sha1.bytes I O
    assert_eq da39a3ee5e6b4b0d3255bfef95601890afd80709 "$(hx O)" "an empty array"
}
# The lengths around the padding: 55 bytes still fit the length field, 56 do not, then a whole block.
test_block_boundaries() {
    data.array.local I O
    for c in 55:c1c8bbdc22796e28c0e15163d20899b65621d65a \
             56:c2db330f6083854c99d4b5bfb6e8f29f201be699 \
             64:0098ba824b5c16427bd7a1122a5a442a25ec644d \
             65:11655326c708d70319be2610e8a57d9a5b959d3b; do
        data.array.repeat I "${c%%:*}" 97; crypto.hash.sha1.bytes I O; assert_eq "${c#*:}" "$(hx O)" "length ${c%%:*}"
    done
}
test_same_array() {
    data.array.global I
    h 616263 I; crypto.hash.sha1.bytes I I; assert_eq a9993e364706816aba3e25717850c26c9cd0d89d "$(hx I)" "OUT may be IN"
}
test_bad_arguments() {
    data.array.local I
    h 61 I
    assert_rc 2 'crypto.hash.sha1.bytes I'
    assert_rc 2 'crypto.hash.sha1.bytes I notarray'
    assert_rc 2 'crypto.hash.sha1.bytes notarray I'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.global O
    h 616263 I
    case $TEST_SHELL in
        bash) _budget=10000 _n=5 ;;     # pure bash: one block, one arithmetic command per round (~2.3 ms)
        zsh) _budget=4000 _n=5 ;;       # pure zsh: one block, one arithmetic command (~0.9 ms)
        bash3|dash|ksh) _budget=15000 _n=5 ;; # portable default (~3.6 ms) / the eval'd block of sh (~3.2 ms)
    esac
    assert_perf "$_budget" "$_n" "crypto.hash.sha1.bytes I O"
}
