# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: crypto.hash.sha1.str
# import: crypto.hash.sha1.bytes
# import: data.bytes.fromhex
# import: data.bytes.tohex
# import: data.array
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

# FIPS 180-4 vectors: the empty string, "abc" and the 448-bit message.
test_vectors() {
    crypto.hash.sha1.str '' r;    assert_eq da39a3ee5e6b4b0d3255bfef95601890afd80709 "$r"
    crypto.hash.sha1.str abc r;   assert_eq a9993e364706816aba3e25717850c26c9cd0d89d "$r"
    crypto.hash.sha1.str abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq r
    assert_eq 84983e441c3bd26ebaae4aa1f95129e5e54670f1 "$r"
}

test_print_and_outvar() {
    assert_out a9993e364706816aba3e25717850c26c9cd0d89d 'crypto.hash.sha1.str abc'
    assert_out a9993e364706816aba3e25717850c26c9cd0d89d 'crypto.hash.sha1.str abc ""'
    r=stale; crypto.hash.sha1.str abc r; assert_eq a9993e364706816aba3e25717850c26c9cd0d89d "$r"
}

# The same bytes through the array function: UTF-8 (two bytes for e-acute, three for the euro sign) and
# text with spaces, a newline, a glob character and a quote.
test_same_as_bytes() {
    data.array.local I O
    h c3a9 I; crypto.hash.sha1.bytes I O; crypto.hash.sha1.str "é" r; assert_eq "$(hx O)" "$r" "e-acute"
    h e282ac I; crypto.hash.sha1.bytes I O; crypto.hash.sha1.str "€" r; assert_eq "$(hx O)" "$r" "euro sign"
    h 6120620a2a27 I; crypto.hash.sha1.bytes I O
    crypto.hash.sha1.str "a b
*'" r; assert_eq "$(hx O)" "$r" "spaces, newline, glob, quote"
}

test_block_boundaries() {
    data.array.local I O
    for n in 55 56 63 64 65 119 120 128; do
        s=$(i=0; while [ $i -lt $n ]; do printf a; i=$((i + 1)); done)
        data.array.repeat I "$n" 97; crypto.hash.sha1.bytes I O
        crypto.hash.sha1.str "$s" r; assert_eq "$(hx O)" "$r" "length $n"
    done
}

test_text_is_not_run() {
    crypto.hash.sha1.str '$(touch pwned)' r
    assert_fails '[ -e pwned ]' "nothing was run"
    assert_eq 40 "${#r}"
}

test_no_leaks() {
    skip_on dash "data.array.local is a global array there, emptied on each call" && return 0
    crypto.hash.sha1.str abc r
    assert_no_vars __chs1s "internal names left behind"
}

test_bad_arguments() {
    assert_rc 2 'crypto.hash.sha1.str'
    assert_rc 2 'crypto.hash.sha1.str a b c'
    assert_rc 2 "crypto.hash.sha1.str a 'bad name'"
    assert_rc 2 'crypto.hash.sha1.str a 1x'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        bash)     _budget=10000 ;;   # measured 2.3 ms: sha1.bytes plus fromstr and tohex, no process
        zsh)      _budget=5000 ;;    # measured 0.95 ms
        bash3)    _budget=15000 ;;   # measured 3.6 ms
        dash|ksh)       _budget=30000 ;;   # measured 8.0 ms (ext.bytes.dump in fromstr forks once)
    esac
    assert_perf "$_budget" 5 'crypto.hash.sha1.str abc r'
}
