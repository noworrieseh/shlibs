# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: crypto.hash.sha384.str
# import: crypto.hash.sha384.bytes
# import: data.bytes.fromhex
# import: data.bytes.tohex
# import: data.array
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

# FIPS 180-4 vectors: the empty string, "abc" and the 896-bit message.
test_vectors() {
    crypto.hash.sha384.str '' r
    assert_eq 38b060a751ac96384cd9327eb1b1e36a21fdb71114be07434c0cc7bf63f6e1da274edebfe76f65fbd51ad2f14898b95b "$r"
    crypto.hash.sha384.str abc r
    assert_eq cb00753f45a35e8bb5a03d699ac65007272c32ab0eded1631a8b605a43ff5bed8086072ba1e7cc2358baeca134c825a7 "$r"
    crypto.hash.sha384.str abcdefghbcdefghicdefghijdefghijkefghijklfghijklmghijklmnhijklmnoijklmnopjklmnopqklmnopqrlmnopqrsmnopqrstnopqrstu r
    assert_eq 09330c33f71147e83d192fc782cd1b4753111b173b3b05d22fa08086e3b0f712fcc7c71a557e2db966c3e9fa91746039 "$r"
}

test_print_and_outvar() {
    _abc=cb00753f45a35e8bb5a03d699ac65007272c32ab0eded1631a8b605a43ff5bed8086072ba1e7cc2358baeca134c825a7
    assert_out "$_abc" 'crypto.hash.sha384.str abc'
    assert_out "$_abc" 'crypto.hash.sha384.str abc ""'
    r=stale; crypto.hash.sha384.str abc r; assert_eq "$_abc" "$r"
}

# The same bytes through the array function: UTF-8 (two bytes for e-acute, three for the euro sign) and
# text with spaces, a newline, a glob character and a quote.
test_same_as_bytes() {
    data.array.local I O
    h c3a9 I; crypto.hash.sha384.bytes I O; crypto.hash.sha384.str "é" r; assert_eq "$(hx O)" "$r" "e-acute"
    h e282ac I; crypto.hash.sha384.bytes I O; crypto.hash.sha384.str "€" r; assert_eq "$(hx O)" "$r" "euro sign"
    h 6120620a2a27 I; crypto.hash.sha384.bytes I O
    crypto.hash.sha384.str "a b
*'" r; assert_eq "$(hx O)" "$r" "spaces, newline, glob, quote"
}

# 128-byte blocks and a 16-byte length: lengths just short of, at and past 112 and 128.
test_block_boundaries() {
    data.array.local I O
    for n in 55 111 112 113 119 127 128 129 240; do
        s=$(i=0; while [ $i -lt $n ]; do printf a; i=$((i + 1)); done)
        data.array.repeat I "$n" 97; crypto.hash.sha384.bytes I O
        crypto.hash.sha384.str "$s" r; assert_eq "$(hx O)" "$r" "length $n"
    done
}

test_text_is_not_run() {
    crypto.hash.sha384.str '$(touch pwned)' r
    assert_fails '[ -e pwned ]' "nothing was run"
    assert_eq 96 "${#r}"
}

test_no_leaks() {
    skip_on dash "data.array.local is a global array there, emptied on each call" && return 0
    crypto.hash.sha384.str abc r
    assert_no_vars __chs3s "internal names left behind"
}

test_bad_arguments() {
    assert_rc 2 'crypto.hash.sha384.str'
    assert_rc 2 'crypto.hash.sha384.str a b c'
    assert_rc 2 "crypto.hash.sha384.str a 'bad name'"
    assert_rc 2 'crypto.hash.sha384.str a 1x'
}

# ---- performance ------------------------------------------------------------

test_perf() {
    case $TEST_SHELL in
        bash)     _budget=15000 ;;   # measured 3.4 ms: sha384.bytes plus fromstr and tohex, no process
        zsh)      _budget=5000 ;;    # measured 1.5 ms
        bash3)    _budget=20000 ;;   # measured 5.0 ms
        dash|ksh)       _budget=40000 ;;   # measured 10 ms (ext.bytes.dump in fromstr forks once)
    esac
    assert_perf "$_budget" 5 'crypto.hash.sha384.str abc r'
}
