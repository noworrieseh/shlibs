# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: crypto.hash._stream
# import: crypto.hash.md5.init
# import: crypto.hash.md5.update
# import: crypto.hash.md5.final
# import: crypto.hash.sha1.init
# import: crypto.hash.sha1.update
# import: crypto.hash.sha1.final
# import: crypto.hash.sha256.init
# import: crypto.hash.sha256.update
# import: crypto.hash.sha256.final
# import: crypto.hash.sha384.init
# import: crypto.hash.sha384.update
# import: crypto.hash.sha384.final
# import: data.array
# import: data.bytes.fromhex
# import: data.bytes.tohex
# import: str.words
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

# crypto.hash._stream (internal): the update and final steps of crypto.hash.md5, .sha1, .sha256 and
# .sha384.
# The hashes' own tests cover their vectors, split points and arguments; these cover what the
# shared code adds: each hash's parameters, the carry at its bounds, a state of one hash given to
# another, and no leaked names.

msg() { __m_w= __m_i=0; while [ "$__m_i" -lt "$1" ]; do __m_w="$__m_w $((__m_i % 251))"; __m_i=$((__m_i + 1)); done; str.words "$__m_w" "$2"; }
# nwords TEXT: the number of words in TEXT, in NW
nwords() { case $TEST_SHELL in zsh) eval 'set -- ${=1}' ;; *) set -- $1 ;; esac; NW=$#; }

# hashlib's digests of bytes 0..B-2 followed by bytes 0..B-1, B the block (64; 128 for SHA-384)
WANT_md5=eb63df111de0269c1f041aa0b161eff6
WANT_sha1=24eb430e79a9b272fa5523fa3a03195df558b6f9
WANT_sha256=85c3bb135868f1433c5ec5f878d8b697acd27f3ed0c9f79af206ea416bca0d38
WANT_sha384=bf66f03bd8c025254326c61407851f6bb769954593af03d6b19c6f0797af926a769efb335c82e5e8c99d16168e2f7854

test_carry_bounds_every_hash() {
    data.array.local A B O
    for h in md5:4:64 sha1:5:64 sha256:8:64 sha384:16:128; do
        n=${h%%:*} w=${h#*:} b=${h##*:}; w=${w%:*}
        msg $((b - 1)) A; msg "$b" B
        __crypto_hash_${n}_init st
        __crypto_hash_${n}_update st A
        nwords "$st"; assert_eq $((w + b)) "$NW" "$n: $((b - 1)) bytes carried"
        __crypto_hash_${n}_update st B
        nwords "$st"; assert_eq $((w + b)) "$NW" "$n: a block run, $((b - 1)) carried again"
        __crypto_hash_${n}_final st O
        eval "want=\$WANT_$n"; assert_eq "$want" "$(hx O)" "$n digest"
        assert_eq '' "$st" "$n: the state is spent"
    done
}
test_other_hash_state_refused() {
    data.array.local A O
    h 61 A
    __crypto_hash_md5_init st;    assert_rc 2 '__crypto_hash_sha1_update st A' "an MD5 state given to SHA-1"
    __crypto_hash_sha1_init st;   assert_rc 2 '__crypto_hash_sha256_final st O' "a SHA-1 state given to SHA-256"
    __crypto_hash_sha256_init st; assert_rc 2 '__crypto_hash_md5_update st A' "a SHA-256 state given to MD5"
    __crypto_hash_sha256_init st; assert_rc 2 '__crypto_hash_sha384_update st A' "a SHA-256 state given to SHA-384"
    __crypto_hash_sha384_init st; assert_rc 2 '__crypto_hash_sha256_final st O' "a SHA-384 state given to SHA-256"
}
# zsh: crypto.sig's functions (ported from their .bash files, crypto/util.zsh) run with
# ksh_arrays, sh_word_split, c_precedences ... set, and options set with localoptions reach the
# functions they call: the hashes, and the generators they run on first use, must not depend on them.
# (sh_word_split once emptied every digest, and RSA-PSS's MGF1 never ended.)
test_caller_options() {
    skip_on "bash bash3 dash ksh" "zsh's options" && return 0
    data.array.local A O
    h 616263 A
    eval 'opts() { setopt localoptions ksharrays shwordsplit cprecedences typesetsilent bashrematch noequals; "$@"; }'
    for n in md5 sha1 sha256 sha384; do
        case $n in
            md5) __CRYPTO_HASH_MD5_BLOCK= ;; sha1) __CRYPTO_HASH_SHA1_BLOCK= ;;
            sha256) __CRYPTO_HASH_SHA256_BLOCK= ;; *) __CRYPTO_HASH_SHA384_BLOCK= ;;
        esac
        opts __crypto_hash_${n}_init st; opts __crypto_hash_${n}_update st A; opts __crypto_hash_${n}_final st O
        data.bytes.tohex O got
        case $n in
            md5) want=900150983cd24fb0d6963f7d28e17f72 ;;
            sha1) want=a9993e364706816aba3e25717850c26c9cd0d89d ;;
            sha256) want=ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad ;;
            sha384) want=cb00753f45a35e8bb5a03d699ac65007272c32ab0eded1631a8b605a43ff5bed8086072ba1e7cc2358baeca134c825a7 ;;
        esac
        assert_eq "$want" "$got" "$n of abc, called and generated under crypto.sig's options"
    done
}
test_no_leaks() {
    data.array.local A O
    msg 70 A
    for n in md5 sha1 sha256 sha384; do
        __crypto_hash_${n}_init st; __crypto_hash_${n}_update st A; __crypto_hash_${n}_final st O
    done
    assert_no_vars _s_
    assert_no_vars __crypto_hash_stream
}

# ---- performance ------------------------------------------------------------

# The shared steps' own cost: an update with no bytes (the state checked, split and written back)
# and a final of an empty message (one padded block), for SHA-256.
test_perf() {
    data.array.local E O
    crypto.hash.sha256.init st
    case $TEST_SHELL in                      # measured (-j 1): empty update / init + final
        bash)  _u=500  _f=10000 ;;           # 0.11 ms / 2.3 ms
        bash3) _u=500  _f=15000 ;;           # 0.11 ms / 3.4 ms
        zsh)   _u=400  _f=5000 ;;            # 0.09 ms / 1.1 ms
        dash|ksh)    _u=1500 _f=16000 ;;           # 0.29 ms / 3.9 ms
    esac
    assert_perf "$_u" 20 '__crypto_hash_sha256_update st E' "an update with no bytes"
    assert_perf "$_f" 5 'crypto.hash.sha256.init s2; __crypto_hash_sha256_final s2 O' "init and final of an empty message"
}
