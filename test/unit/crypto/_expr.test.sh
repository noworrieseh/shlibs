# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: crypto._expr
# import: m.fix.expr
. "$TEST_ROOT/test/unit/crypto/_helpers.sh"

# crypto._expr (internal): the expression fragments of the generators.  Each fragment is checked as
# text (the exact shape the generators rely on: no input mask, folded counts, no spaces) and by
# value, against m.fix.expr where it has the same operation.

# ev FRAG X: the value of FRAG with x=X, in R
ev() { x=$2; eval "R=\$(( $1 ))"; }

test_text() {
    if [ "$TEST_SHELL" = ksh ]; then
        # ksh93 (lib/crypto/_expr.ksh): arithmetic exact only below 2^53, so a 32-bit word is cut before it
        # is shifted left, a doubled word is the word, and the 64-bit fragments are refused
        __crypto_expr_rotl32 _a 5 f;      assert_eq '(((_a&134217727)<<5)|_a>>27)' "$f" rotl32
        __crypto_expr_rotl32_raw _a 5 f;  assert_eq '(((_a&134217727)<<5)|_a>>27)' "$f" rotl32_raw
        __crypto_expr_rotr32 _x 7 f;      assert_eq '(_x>>7|((_x&127)<<25))' "$f" rotr32
        __crypto_expr_rotl32 _t '__CRYPTO_HASH_MD5_S[_i]' f
        assert_eq '(((_t&((1<<(32-__CRYPTO_HASH_MD5_S[_i]))-1))<<__CRYPTO_HASH_MD5_S[_i])|_t>>(32-__CRYPTO_HASH_MD5_S[_i]))' "$f" "a count that is text"
        assert_rc 2 '__crypto_expr_rotr64 _x 1 f' rotr64
        assert_rc 2 '__crypto_expr_shr64 _x 7 f' shr64
        __crypto_expr_dup32 _e f;         assert_eq '_e' "$f" dup32
        __crypto_expr_rotr32x2 _X 7 18 f; assert_eq '((_X>>7|((_X&127)<<25))^(_X>>18|((_X&262143)<<14)))' "$f" rotr32x2
        __crypto_expr_load_be32 'b[0]' 'b[1]' 'b[2]' 'b[3]' f; assert_eq '(b[0]<<24|b[1]<<16|b[2]<<8|b[3])' "$f" load_be32
        assert_rc 2 '__crypto_expr_load_be64 a b c d e g h i f' load_be64
        return 0
    fi
    __crypto_expr_rotl32 _a 5 f;      assert_eq '((_a<<5|_a>>27)&4294967295)' "$f" rotl32
    __crypto_expr_rotl32_raw _a 5 f;  assert_eq '(_a<<5|_a>>27)' "$f" rotl32_raw
    __crypto_expr_rotr32 _x 7 f;      assert_eq '((_x>>7|_x<<25)&4294967295)' "$f" rotr32
    __crypto_expr_rotl32 _t '__CRYPTO_HASH_MD5_S[_i]' f
    assert_eq '((_t<<__CRYPTO_HASH_MD5_S[_i]|_t>>(32-__CRYPTO_HASH_MD5_S[_i]))&4294967295)' "$f" "a count that is text"
    __crypto_expr_rotr64 _x 1 f;      assert_eq '(_x>>1&9223372036854775807|_x<<63)' "$f" rotr64
    __crypto_expr_shr64 _x 7 f;       assert_eq '(_x>>7&144115188075855871)' "$f" shr64
    __crypto_expr_rotr64 _x 0 f;      assert_eq '_x' "$f" "rotr64 by 0"
    __crypto_expr_dup32 _e f;         assert_eq '(_e|_e<<32)' "$f" dup32
    __crypto_expr_rotr32x2 _X 7 18 f; assert_eq '((_X>>7^_X>>18)&4294967295)' "$f" rotr32x2
    __crypto_expr_rotr32x3 _X 6 11 25 f; assert_eq '((_X>>6^_X>>11^_X>>25)&4294967295)' "$f" rotr32x3
    __crypto_expr_load_be32 'b[0]' 'b[1]' 'b[2]' 'b[3]' f; assert_eq '(b[0]<<24|b[1]<<16|b[2]<<8|b[3])' "$f" load_be32
    __crypto_expr_load_le32 'b[0]' 'b[1]' 'b[2]' 'b[3]' f; assert_eq '(b[0]|b[1]<<8|b[2]<<16|b[3]<<24)' "$f" load_le32
    __crypto_expr_load_le32 '${1}' '${2}' '${3}' '${4}' f; assert_eq '(${1}|${2}<<8|${3}<<16|${4}<<24)' "$f" "positional"
    __crypto_expr_load_be64 a b c d e g h i f; assert_eq '(a<<56|b<<48|c<<40|d<<32|e<<24|g<<16|h<<8|i)' "$f" load_be64
    __crypto_expr_load_le64 a b c d e g h i f; assert_eq '(a|b<<8|c<<16|d<<24|e<<32|g<<40|h<<48|i<<56)' "$f" load_le64
    __crypto_expr_rotl32 'a+b' 1 f;   assert_eq '(((a+b)<<1|(a+b)>>31)&4294967295)' "$f" "a compound operand"
}
test_refused() {
    assert_rc 2 "__crypto_expr_rotl32 'a,b' 1 f" "a comma in an operand"
    assert_rc 2 "__crypto_expr_rotl32 a 32 f" "a count of 32"
    assert_rc 2 "__crypto_expr_rotr64 a 64 f" "a count of 64"
    assert_rc 2 "__crypto_expr_rotr64 a n f" "a 64-bit count that is text"
    assert_rc 2 "__crypto_expr_rotr32x3 a 1 2 n f" "a fused count that is text"
    assert_rc 2 "__crypto_expr_rotl32 a 1 'bad name'" "a bad OUT"
    assert_rc 2 "__crypto_expr_load_be32 a b c f" "three bytes"
    assert_rc 2 "__crypto_expr_dup32 a" "no OUT"
}
test_rotations_32() {
    for v in 0 1 2147483648 4294967295 305419896 2882400018; do
        n=0
        while [ $n -lt 32 ]; do
            m.fix.expr rotl u32 x $n g; ev "$g" $v; want=$R
            __crypto_expr_rotl32 x $n f; ev "$f" $v; assert_eq "$want" "$R" "rotl32 $v $n"
            __crypto_expr_rotl32_raw x $n f; ev "$f" $v; assert_eq "$want" "$((R & 4294967295))" "rotl32_raw $v $n"
            m.fix.expr rotr u32 x $n g; ev "$g" $v; want=$R
            __crypto_expr_rotr32 x $n f; ev "$f" $v; assert_eq "$want" "$R" "rotr32 $v $n"
            n=$((n + 1))
        done
    done
}
test_rotations_64() {
    skip_on ksh "ksh93's arithmetic is exact only below 2^53: no 64-bit fragments" && return 0
    for v in 0 1 -1 $((1 << 63)) $(((1 << 63) | 1)) $((0x0123456789abcdef)) $(((1 << 63) - 1)); do
        n=1
        while [ $n -lt 64 ]; do
            m.fix.expr rotr u64 x $n g; ev "$g" $v; want=$R
            __crypto_expr_rotr64 x $n f; ev "$f" $v; assert_eq "$want" "$R" "rotr64 $v $n"
            m.fix.expr shr u64 x $n g; ev "$g" $v; want=$R
            __crypto_expr_shr64 x $n f; ev "$f" $v; assert_eq "$want" "$R" "shr64 $v $n"
            n=$((n + 1))
        done
    done
}
test_fused_sigmas() {
    # SHA-256's S1 by the doubled word equals three rotations XORed together, and s0's two
    __crypto_expr_dup32 x d; __crypto_expr_rotr32x3 X 6 11 25 s; __crypto_expr_rotr32x2 X 7 18 s2
    for v in 0 1 2147483648 4294967295 1359893119; do
        ev "$d" $v; X=$R
        x=$v; eval "got=\$(( $s ))"
        __crypto_expr_rotr32 x 6 a; __crypto_expr_rotr32 x 11 b; __crypto_expr_rotr32 x 25 c
        ev "$a^$b^$c" $v; assert_eq "$R" "$got" "S1 of $v"
        x=$v; eval "got=\$(( $s2 ))"
        __crypto_expr_rotr32 x 7 a; __crypto_expr_rotr32 x 18 b
        ev "$a^$b" $v; assert_eq "$R" "$got" "the rotations of s0 of $v"
    done
}
test_loads() {
    b0=0 b1=127 b2=128 b3=255 b4=1 b5=2 b6=254 b7=129
    __crypto_expr_load_be32 b0 b1 b2 b3 f; eval "R=\$(( $f ))"; assert_eq $((0x007f80ff)) "$R" be32
    __crypto_expr_load_le32 b0 b1 b2 b3 f; eval "R=\$(( $f ))"; assert_eq $((0xff807f00)) "$R" le32
    [ "$TEST_SHELL" != ksh ] || return 0     # no 64-bit loads in ksh93 (test_text)
    __crypto_expr_load_be64 b0 b1 b2 b3 b4 b5 b6 b7 f; eval "R=\$(( $f ))"; assert_eq $((0x007f80ff0102fe81)) "$R" be64
    __crypto_expr_load_le64 b7 b6 b5 b4 b3 b2 b1 b0 f; eval "R=\$(( $f ))"; assert_eq $((0x007f80ff0102fe81)) "$R" le64
}
test_templates() {
    # a fragment over ${1} .. ${N}, with operands put in by set -- and eval (the dash idiom; zsh's
    # ${(e)T} does the same expansion): the text a direct call makes
    if [ "$TEST_SHELL" != ksh ]; then      # no 64-bit rotation in ksh93 (test_text)
        __crypto_expr_rotr64 '${1}' 14 t; __crypto_expr_rotr64 _e 14 want
        set -- _e; eval "got=\"$t\""; assert_eq "$want" "$got" "a rotation"
    fi
    __crypto_expr_load_be32 '${1}' '${2}' '${3}' '${4}' t
    __crypto_expr_load_be32 '${5}' '${6}' '${7}' '${8}' want
    set -- '${5}' '${6}' '${7}' '${8}'; eval "got=\"$t\""; assert_eq "$want" "$got" "a load of positional bytes"
    __crypto_expr_load_le32 '${1}' '${2}' '${3}' '${4}' t
    __crypto_expr_load_le32 '_m[_o+4]' '_m[_o+5]' '_m[_o+6]' '_m[_o+7]' want
    set -- '_m[_o+4]' '_m[_o+5]' '_m[_o+6]' '_m[_o+7]'; eval "got=\"$t\""; assert_eq "$want" "$got" "a load of subscripts"
    case $t in *[\"\\\`]*) fail "a template with a quote, backslash or backquote: $t" ;; esac
}
test_no_leaks() {
    __crypto_expr_rotr64 x 5 f; __crypto_expr_load_be32 a b c d f
    assert_no_vars __ce_
}

# ---- performance ------------------------------------------------------------

# Generation time only (a generator makes each fragment once, as a template: see crypto._expr).
# Measured: a rotation 45 us in bash and zsh, 18 us in dash; a load of subscripts 160 and 72 us.
test_perf() {
    case $TEST_SHELL in dash) _r=100 _l=300 ;; *) _r=200 _l=650 ;; esac
    assert_perf "$_r" 200 '__crypto_expr_rotl32 _a 5 f' "one rotation fragment"
    assert_perf "$_l" 100 "__crypto_expr_load_be32 'b[0]' 'b[1]' 'b[2]' 'b[3]' f" "one load fragment"
}
