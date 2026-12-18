# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: crypto.hash.sha256.bytes
# import: crypto.hash.sha256.init
# import: crypto.hash.sha256.update
# import: crypto.hash.sha256.final
# import: data.bytes.fromhex
# import: data.bytes.tohex
# import: data.array
# import: str.words
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

# msg N NAME: the byte array NAME of N bytes, byte i being i mod 251
msg() {
    __m_w= __m_i=0
    while [ "$__m_i" -lt "$1" ]; do __m_w="$__m_w $((__m_i % 251))"; __m_i=$((__m_i + 1)); done
    str.words "$__m_w" "$2"
}
# ref N: the digest of msg N by Python's hashlib, in REF (empty when there is no python3)
ref() {
    REF=$(python3 -c "import hashlib,sys; print(hashlib.sha256(bytes(i % 251 for i in range(int(sys.argv[1])))).hexdigest())" "$1" 2>/dev/null)
}
# chunked NAME N K: the incremental digest of NAME (N bytes) fed K bytes at a time, in hex in GOT
chunked() {
    data.array.local __c_p __c_o
    crypto.hash.sha256.init __c_st
    __c_off=0
    while [ "$__c_off" -lt "$2" ]; do
        data.array.slice "$1" "$__c_off" "$3" __c_p
        crypto.hash.sha256.update __c_st __c_p || { GOT="update failed at $__c_off"; return; }
        __c_off=$((__c_off + $3))
    done
    crypto.hash.sha256.final __c_st __c_o || { GOT="final failed"; return; }
    GOT=$(hx __c_o)
}

# The digest does not depend on how the message is cut: every length from 0 past two blocks, cut
# just short of, at and just past a block, and against an independent implementation.
test_partition() {
    data.array.local M O
    case $TEST_SHELL in
        dash|ksh) _lens='0 1 55 56 63 64 65 119 120 127 128 129 140' ;;  # dash: one block costs about 3 ms
        *)  _lens=$(i=0; while [ $i -le 140 ]; do printf '%s ' $i; i=$((i + 1)); done) ;;
    esac
    for n in $_lens; do
        msg "$n" M
        crypto.hash.sha256.bytes M O; one=$(hx O)
        ref "$n"; [ -z "$REF" ] || assert_eq "$REF" "$one" "$n bytes: one-shot against hashlib"
        for k in 63 64 65; do
            chunked M "$n" "$k"; assert_eq "$one" "$GOT" "$n bytes in pieces of $k"
        done
    done
}
test_small_and_uneven_pieces() {
    data.array.local M P O
    for n in 1 63 64 65 129; do
        msg "$n" M; crypto.hash.sha256.bytes M O; one=$(hx O)
        chunked M "$n" 1; assert_eq "$one" "$GOT" "$n bytes one at a time"
    done
    msg 300 M; crypto.hash.sha256.bytes M O; one=$(hx O)
    crypto.hash.sha256.init st
    for cut in 0:7 7:100 107:0 107:64 171:129; do
        data.array.slice M "${cut%%:*}" "${cut#*:}" P; crypto.hash.sha256.update st P
    done
    crypto.hash.sha256.final st O; assert_eq "$one" "$(hx O)" "uneven pieces, an empty one included"
}
test_large_pieces() {
    data.array.local M O
    msg 8193 M; crypto.hash.sha256.bytes M O; one=$(hx O)
    ref 8193; [ -z "$REF" ] || assert_eq "$REF" "$one"
    chunked M 8193 8192; assert_eq "$one" "$GOT" "8192 then 1"
}
# A copy of the state forks the hash; the original goes on unchanged.
test_fork() {
    data.array.local A B O
    h 616263 A
    crypto.hash.sha256.init st; crypto.hash.sha256.update st A
    st2=$st
    crypto.hash.sha256.final st O; assert_eq ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad "$(hx O)"
    h 64 B; crypto.hash.sha256.update st2 B; crypto.hash.sha256.final st2 O
    data.array.local C; h 61626364 C; crypto.hash.sha256.bytes C O; want=$(hx O)
    crypto.hash.sha256.init s3; crypto.hash.sha256.update s3 A; crypto.hash.sha256.update s3 B
    crypto.hash.sha256.final s3 O; assert_eq "$want" "$(hx O)"
}
test_bad_states() {
    data.array.local A
    h 61 A
    assert_rc 2 'crypto.hash.sha256.update nostate A' "unset"
    st=''; assert_rc 2 'crypto.hash.sha256.update st A' "empty"
    st='1 2 3'; assert_rc 2 'crypto.hash.sha256.update st A' "too few words"
    st='1 2 3 4 5 6 7 8 1'; assert_rc 2 'crypto.hash.sha256.update st A' "a carry that does not match TOTAL"
    st='1 2 3 4 5 6 7 8 01'; assert_rc 2 'crypto.hash.sha256.update st A' "a leading zero"
    st='1 2 3 4 5 6 7 8 0 $(touch pwned)'; assert_rc 2 'crypto.hash.sha256.update st A' "text that is not numbers"
    assert_fails '[ -e pwned ]' "nothing was run"
    crypto.hash.sha256.init st
    assert_rc 2 'crypto.hash.sha256.update st notarray'
    assert_rc 2 "crypto.hash.sha256.update 'bad name' A"
    assert_rc 2 'crypto.hash.sha256.update st'
}

test_perf() {
    data.array.local M
    msg 64 M
    crypto.hash.sha256.init st
    case $TEST_SHELL in
        bash) _budget=6000 ;;          # one block, about 1.2 ms, and the state text
        zsh) _budget=2500 ;;           # one block, about 0.4 ms
        bash3|dash|ksh) _budget=15000 ;;     # the portable default / the eval'd block of sh.sh
    esac
    assert_perf "$_budget" 5 'crypto.hash.sha256.update st M' 'one 64-byte block'
}
