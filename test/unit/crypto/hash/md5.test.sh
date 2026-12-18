# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: crypto.hash.md5.bytes
# import: crypto.hash.md5.init
# import: crypto.hash.md5.update
# import: crypto.hash.md5.final
# import: data.array
# import: data.bytes.fromhex
# import: data.bytes.fromstr
# import: data.bytes.tohex
# import: str.words
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

# The seven vectors of RFC 1321, section A.5.
test_rfc_vectors() {
    data.array.local I O
    for pair in \
        ':d41d8cd98f00b204e9800998ecf8427e' \
        'a:0cc175b9c0f1b6a831c399e269772661' \
        'abc:900150983cd24fb0d6963f7d28e17f72' \
        'message digest:f96b697d7cb7938d525a2f31aaf161d0' \
        'abcdefghijklmnopqrstuvwxyz:c3fcd3d76192e4007dfb496cca67e13b' \
        'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789:d174ab98d277d9f5a5611c2c9f419d9f' \
        '12345678901234567890123456789012345678901234567890123456789012345678901234567890:57edf4a22be3c955ac49da2e2107b67a'; do
        data.bytes.fromstr "${pair%%:*}" I
        crypto.hash.md5.bytes I O
        assert_eq "${pair#*:}" "$(hx O)" "RFC 1321: ${pair%%:*}"
    done
}

# msg N NAME: the byte array NAME of N bytes, byte i being i mod 251.
msg() {
    __m_w= __m_i=0
    while [ "$__m_i" -lt "$1" ]; do __m_w="$__m_w $((__m_i % 251))"; __m_i=$((__m_i + 1)); done
    str.words "$__m_w" "$2"
}
# ref N: hashlib's md5 of msg N, in REF (empty when there is no python3).
ref() {
    REF=$(python3 -c "import hashlib,sys; print(hashlib.md5(bytes(i % 251 for i in range(int(sys.argv[1])))).hexdigest())" "$1" 2>/dev/null)
}
# chunked NAME N K: the incremental digest of NAME (N bytes) fed K bytes at a time, in hex in GOT.
chunked() {
    data.array.local __c_p __c_o
    crypto.hash.md5.init __c_st || { GOT="init failed"; return; }
    __c_off=0
    while [ "$__c_off" -lt "$2" ]; do
        data.array.slice "$1" "$__c_off" "$3" __c_p
        crypto.hash.md5.update __c_st __c_p || { GOT="update failed at $__c_off"; return; }
        __c_off=$((__c_off + $3))
    done
    crypto.hash.md5.final __c_st __c_o || { GOT="final failed"; return; }
    GOT=$(hx __c_o)
}

# Every length from 0 past two blocks, cut just short of, at and just past a block, and against an
# independent implementation.  MD5's bit-length field is little-endian, so these lengths also cover
# the boundary where it changes byte (255/256 bytes) in all eight positions.
test_partition() {
    data.array.local M O
    case $TEST_SHELL in
        dash|ksh) _lens='0 1 55 56 63 64 65 119 120 127 128 129 140 255 256 511' ;;
        *)  _lens=$(i=0; while [ $i -le 142 ]; do printf '%s ' $i; i=$((i + 1)); done) ;;
    esac
    for n in $_lens; do
        msg "$n" M
        crypto.hash.md5.bytes M O; one=$(hx O)
        ref "$n"; [ -z "$REF" ] || assert_eq "$REF" "$one" "$n bytes: one-shot against hashlib"
        for k in 63 64 65; do
            chunked M "$n" "$k"; assert_eq "$one" "$GOT" "$n bytes in pieces of $k"
        done
    done
}
test_small_and_uneven_pieces() {
    data.array.local M P O
    for n in 1 63 64 65 129; do
        msg "$n" M; crypto.hash.md5.bytes M O; one=$(hx O)
        chunked M "$n" 1; assert_eq "$one" "$GOT" "$n bytes one at a time"
    done
    msg 300 M; crypto.hash.md5.bytes M O; one=$(hx O)
    crypto.hash.md5.init st
    for cut in 0:7 7:100 107:0 107:64 171:129; do
        data.array.slice M "${cut%%:*}" "${cut#*:}" P; crypto.hash.md5.update st P
    done
    crypto.hash.md5.final st O; assert_eq "$one" "$(hx O)" "uneven pieces, an empty one included"
}
test_large() {
    data.array.local M O
    msg 8193 M; crypto.hash.md5.bytes M O; one=$(hx O)
    ref 8193; [ -z "$REF" ] || assert_eq "$REF" "$one"
    chunked M 8193 8192; assert_eq "$one" "$GOT" "8192 then 1"
}
test_same_array_and_fork() {
    data.array.local A B C O
    h 616263 A
    crypto.hash.md5.bytes A A
    assert_eq 900150983cd24fb0d6963f7d28e17f72 "$(hx A)" "OUT may be IN"
    h 616263 A
    crypto.hash.md5.init st; crypto.hash.md5.update st A
    st2=$st
    crypto.hash.md5.final st O
    assert_eq 900150983cd24fb0d6963f7d28e17f72 "$(hx O)"
    h 64 B; crypto.hash.md5.update st2 B; crypto.hash.md5.final st2 O
    got=$(hx O)
    h 61626364 C; crypto.hash.md5.bytes C O; want=$(hx O)
    assert_eq "$want" "$got" "a copy of the state forks the hash"
}
test_bad_arguments_and_states() {
    data.array.local A O
    h 61 A
    assert_rc 2 'crypto.hash.md5.bytes A'
    assert_rc 2 'crypto.hash.md5.bytes A notarray'
    assert_rc 2 'crypto.hash.md5.final st notarray'
    assert_rc 2 'crypto.hash.md5.update nostate A' "unset state"
    st=''; assert_rc 2 'crypto.hash.md5.update st A' "empty"
    st='1 2 3 4'; assert_rc 2 'crypto.hash.md5.update st A' "too few words"
    st='1 2 3 4 5 6 7 8'; assert_rc 2 'crypto.hash.md5.update st A' "too many words"
    st='1 2 3 4 1'; assert_rc 2 'crypto.hash.md5.update st A' "a carry that does not match TOTAL"
    st='1 2 3 4 01'; assert_rc 2 'crypto.hash.md5.update st A' "a leading zero"
    st='1 2 3 4 0 $(touch pwned)'; assert_rc 2 'crypto.hash.md5.update st A' "text that is not numbers"
    assert_fails '[ -e pwned ]' "nothing was run"
    crypto.hash.md5.init st
    assert_rc 2 'crypto.hash.md5.update st notarray'
    assert_rc 2 "crypto.hash.md5.update 'bad name' A"
    assert_rc 2 'crypto.hash.md5.update st'
    crypto.hash.md5.final st O
    assert_rc 2 'crypto.hash.md5.update st A' "a spent state"
    assert_rc 2 'crypto.hash.md5.final st O' "a spent state"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    data.array.local M O
    msg 64 M
    crypto.hash.md5.init st
    case $TEST_SHELL in
        bash)     _one=10000 _upd=5000 ;;  # measured: 2.6 ms one-shot, 0.9 ms update
        zsh)      _one=3000  _upd=1000 ;;  # measured: 0.8 ms one-shot, 0.22 ms update
        bash3|dash|ksh) _one=10000 _upd=5000 ;;  # measured: 4.0 ms one-shot, 1.1 ms update
    esac
    assert_perf "$_one" 5 "crypto.hash.md5.bytes M O" 'one block, one-shot'
    assert_perf "$_upd" 5 'crypto.hash.md5.update st M' 'one block, incremental'
}
