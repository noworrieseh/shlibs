# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: crypto.hash.sha256.str
# import: crypto.hash.sha256.bytes
# import: data.bytes.fromhex
# import: data.bytes.tohex
# import: data.array
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

# FIPS 180-4 vectors: the empty string, "abc" and the 448-bit message.
test_vectors() {
    crypto.hash.sha256.str '' r;  assert_eq e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855 "$r"
    crypto.hash.sha256.str abc r; assert_eq ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad "$r"
    crypto.hash.sha256.str abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq r
    assert_eq 248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1 "$r"
}

test_print_and_outvar() {
    assert_out ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad 'crypto.hash.sha256.str abc'
    assert_out ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad 'crypto.hash.sha256.str abc ""'
    r=stale; crypto.hash.sha256.str abc r
    assert_eq ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad "$r"
}

# The same bytes through the array function: UTF-8 (two bytes for e-acute, three for the euro sign) and
# text with spaces, a newline, a glob character and a quote.
test_same_as_bytes() {
    data.array.local I O
    h c3a9 I; crypto.hash.sha256.bytes I O; crypto.hash.sha256.str "é" r; assert_eq "$(hx O)" "$r" "e-acute"
    h e282ac I; crypto.hash.sha256.bytes I O; crypto.hash.sha256.str "€" r; assert_eq "$(hx O)" "$r" "euro sign"
    h 6120620a2a27 I; crypto.hash.sha256.bytes I O
    crypto.hash.sha256.str "a b
*'" r; assert_eq "$(hx O)" "$r" "spaces, newline, glob, quote"
}

test_block_boundaries() {
    data.array.local I O
    for n in 55 56 63 64 65 119 120 128; do
        s=$(i=0; while [ $i -lt $n ]; do printf a; i=$((i + 1)); done)
        data.array.repeat I "$n" 97; crypto.hash.sha256.bytes I O
        crypto.hash.sha256.str "$s" r; assert_eq "$(hx O)" "$r" "length $n"
    done
}

test_text_is_not_run() {
    crypto.hash.sha256.str '$(touch pwned)' r
    assert_fails '[ -e pwned ]' "nothing was run"
    assert_eq 64 "${#r}"
}

test_no_leaks() {
    skip_on dash "data.array.local is a global array there, emptied on each call" && return 0
    crypto.hash.sha256.str abc r
    assert_no_vars __chs2s "internal names left behind"
}

test_bad_arguments() {
    assert_rc 2 'crypto.hash.sha256.str'
    assert_rc 2 'crypto.hash.sha256.str a b c'
    assert_rc 2 "crypto.hash.sha256.str a 'bad name'"
    assert_rc 2 'crypto.hash.sha256.str a 1x'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        bash)     _budget=10000 ;;   # measured 2.8 ms: sha256.bytes plus fromstr and tohex, no process
        zsh)      _budget=5000 ;;    # measured 1.3 ms
        bash3)    _budget=15000 ;;   # measured 4.0 ms
        dash|ksh)       _budget=35000 ;;   # measured 8.8 ms (ext.bytes.dump in fromstr forks once)
    esac
    assert_perf "$_budget" 5 'crypto.hash.sha256.str abc r'
}
