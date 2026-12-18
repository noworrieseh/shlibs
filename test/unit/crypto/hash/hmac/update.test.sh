# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: crypto.hash.hmac.bytes
# import: crypto.hash.hmac.init
# import: crypto.hash.hmac.update
# import: crypto.hash.hmac.final
# import: data.bytes.fromhex
# import: data.bytes.fromstr
# import: data.bytes.tohex
# import: data.array
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

# imac KEY MSG K: the incremental HMAC of the arrays KEY and MSG, MSG fed K bytes at a time, in GOT
imac() {
    data.array.local __i_p __i_o
    data.array.length "$2" __i_n
    crypto.hash.hmac.init "$1" __i_st || { GOT="init failed"; return; }
    __i_off=0
    while [ "$__i_off" -lt "$__i_n" ]; do
        data.array.slice "$2" "$__i_off" "$3" __i_p
        crypto.hash.hmac.update __i_st __i_p || { GOT="update failed"; return; }
        __i_off=$((__i_off + $3))
    done
    crypto.hash.hmac.final __i_st __i_o || { GOT="final failed"; return; }
    GOT=$(hx __i_o)
}

# RFC 4231 test cases 2 (a short key) and 6 (a 131-byte key, hashed first)
test_rfc4231() {
    data.array.local K M
    data.bytes.fromstr Jefe K; data.bytes.fromstr 'what do ya want for nothing?' M
    imac K M 5; assert_eq 5bdcc146bf60754e6a042426089575c75a003f089d2739839dec58b964ec3843 "$GOT" "case 2"
    data.array.repeat K 131 170; data.bytes.fromstr 'Test Using Larger Than Block-Size Key - Hash Key First' M
    imac K M 7; assert_eq 60e431591ee0b67f0d8a26aacbf5b77f8e0bc6213728c5140546040f0ee37f54 "$GOT" "case 6"
}
# Against the one-shot function: keys around a block, messages around one and two blocks, cut evenly.
test_against_one_shot() {
    data.array.local K M O
    for kn in 0 3 64 65; do
        data.array.repeat K "$kn" 11
        for mn in 0 1 63 64 65 130; do
            data.array.repeat M "$mn" 7
            crypto.hash.hmac.bytes K M O; want=$(hx O)
            for k in 1 64; do
                case $TEST_SHELL in dash|ksh) ;; *) false ;; esac && [ "$k" = 1 ] && [ "$mn" -gt 65 ] && continue   # dash: a block per call
                imac K M "$k"; assert_eq "$want" "$GOT" "key $kn, message $mn, pieces of $k"
            done
        done
    done
}
test_spent_and_bad() {
    data.array.local K M O
    h 6b K; h 6d M
    crypto.hash.hmac.init K st; crypto.hash.hmac.update st M; crypto.hash.hmac.final st O
    assert_empty "$st" "the state is spent"
    assert_rc 2 'crypto.hash.hmac.update st M'
    assert_rc 2 'crypto.hash.hmac.final st O'
    st='1 2 3'; assert_rc 2 'crypto.hash.hmac.update st M' "no /"
    st='1/x'; assert_rc 2 'crypto.hash.hmac.update st M' "not numbers"
    assert_rc 2 'crypto.hash.hmac.init notarray st'
    assert_rc 2 "crypto.hash.hmac.init K 'bad name'"
}

test_perf() {
    data.array.local K M
    h 6b6b K; data.array.repeat M 64 7
    crypto.hash.hmac.init K st
    case $TEST_SHELL in bash) _budget=10000 ;; zsh) _budget=5000 ;; *) _budget=25000 ;; esac   # one block
    assert_perf "$_budget" 5 'crypto.hash.hmac.update st M' 'one 64-byte block'
}
