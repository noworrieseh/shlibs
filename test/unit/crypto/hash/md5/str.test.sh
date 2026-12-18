# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: crypto.hash.md5.str
# import: crypto.hash.md5.bytes
# import: data.bytes.fromhex
# import: data.bytes.tohex
# import: data.array
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

# Vectors of RFC 1321, section A.5.
test_rfc_vectors() {
    for pair in \
        ':d41d8cd98f00b204e9800998ecf8427e' \
        'a:0cc175b9c0f1b6a831c399e269772661' \
        'abc:900150983cd24fb0d6963f7d28e17f72' \
        'message digest:f96b697d7cb7938d525a2f31aaf161d0' \
        'abcdefghijklmnopqrstuvwxyz:c3fcd3d76192e4007dfb496cca67e13b' \
        'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789:d174ab98d277d9f5a5611c2c9f419d9f' \
        '12345678901234567890123456789012345678901234567890123456789012345678901234567890:57edf4a22be3c955ac49da2e2107b67a'; do
        crypto.hash.md5.str "${pair%%:*}" r
        assert_eq "${pair#*:}" "$r" "RFC 1321: ${pair%%:*}"
    done
}

test_print_and_outvar() {
    assert_out 900150983cd24fb0d6963f7d28e17f72 'crypto.hash.md5.str abc'
    assert_out 900150983cd24fb0d6963f7d28e17f72 'crypto.hash.md5.str abc ""'
    r=stale; crypto.hash.md5.str abc r; assert_eq 900150983cd24fb0d6963f7d28e17f72 "$r"
}

# The same bytes through the array function: text, spaces, a newline, quotes, glob characters, and
# UTF-8 (two bytes for e-acute, three for the euro sign).
test_same_as_bytes() {
    data.array.local I O
    h c3a9 I; crypto.hash.md5.bytes I O; crypto.hash.md5.str "é" r; assert_eq "$(hx O)" "$r" "e-acute"
    h e282ac I; crypto.hash.md5.bytes I O; crypto.hash.md5.str "€" r; assert_eq "$(hx O)" "$r" "euro sign"
    h 6120620a2a27 I; crypto.hash.md5.bytes I O
    crypto.hash.md5.str "a b
*'" r; assert_eq "$(hx O)" "$r" "spaces, newline, glob, quote"
}

test_block_boundaries() {
    data.array.local I O
    for n in 55 56 63 64 65 119 120 128; do
        s=$(i=0; while [ $i -lt $n ]; do printf a; i=$((i + 1)); done)
        data.array.repeat I "$n" 97; crypto.hash.md5.bytes I O
        crypto.hash.md5.str "$s" r; assert_eq "$(hx O)" "$r" "length $n"
    done
}

test_text_is_not_run() {
    crypto.hash.md5.str '$(touch pwned)' r
    assert_fails '[ -e pwned ]' "nothing was run"
    assert_eq 32 "${#r}"
}

test_no_leaks() {
    skip_on dash "data.array.local is a global array there, emptied on each call" && return 0
    crypto.hash.md5.str abc r
    assert_no_vars __chms "internal names left behind"
}

test_bad_arguments() {
    assert_rc 2 'crypto.hash.md5.str'
    assert_rc 2 'crypto.hash.md5.str a b c'
    assert_rc 2 "crypto.hash.md5.str a 'bad name'"
    assert_rc 2 'crypto.hash.md5.str a 1x'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        bash)     _budget=10000 ;;   # measured 2.0 ms: md5.bytes plus fromstr and tohex, no process
        zsh)      _budget=4000 ;;    # measured 0.8 ms
        bash3)    _budget=10000 ;;   # measured 2.8 ms
        dash|ksh)       _budget=30000 ;;   # measured 7.2 ms (ext.bytes.dump in fromstr forks once)
    esac
    assert_perf "$_budget" 5 'crypto.hash.md5.str abc r'
}
