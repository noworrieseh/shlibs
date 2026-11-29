shlibs.import data.array.isarray data.array.global
shlibs.import data.array.isarray

# See bytes for the contract.  bash 4.3+: pure bash (no external tools), first taken from bashcurl's
# bash_crypto.sh and then rewritten for speed; byte arrays are passed by name (namerefs).
# Written for bash 4.3+: an older bash runs the portable default instead.
#if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/crypto/hash/sha384/bytes"; return; fi
if shlibs.bashbefore 4 3; then return 1; fi

shlibs.import crypto.util crypto.hash.md_pad m.fix.toword data.array.map data.array.local data.bytes.fromwords

# data.array.map calls FUNC VALUE OUTVAR; m.fix.toword takes the type first.  These are i64 words,
# with constants above 2^63 wrapping to the same bits (and readable in zsh, which shares the tables).
__crypto_hash_sha384_toword() { m.fix.toword i64 "0x$1" "$2"; }

# ---------------------------------------------------------------------------
# SHA-384 (SHA-512 compression with the SHA-384 IV and 384-bit output)
# ---------------------------------------------------------------------------

# Performance notes (see DESIGN.md): bash arithmetic is 64-bit, so each SHA-512 word is one integer
# (additions wrap mod 2^64 by themselves; ">>" is an arithmetic shift, so every right shift is
# masked).  A whole round is ONE arithmetic command with no function calls, and the round
# constants are integers, not hex strings sliced on every round.
# Each arithmetic command ends in ",1": a "((...))" whose value is 0 has status 1, which would
# end a script running under set -e.

# Round constants K[0..79] as integers (those above 2^63 wrap to negative, which is the same bits),
# converted once, when this file is sourced, by data.array.map with m.fix.toword: zsh, which shares
# this table (sha384.zsh), refuses a literal above 2^63 where bash wraps it.
data.array.isarray __CRYPTO_HASH_SHA384_K || data.array.global __CRYPTO_HASH_SHA384_K
data.array.map __CRYPTO_HASH_SHA384_K __crypto_hash_sha384_toword \
  428a2f98d728ae22 7137449123ef65cd b5c0fbcfec4d3b2f e9b5dba58189dbbc \
  3956c25bf348b538 59f111f1b605d019 923f82a4af194f9b ab1c5ed5da6d8118 \
  d807aa98a3030242 12835b0145706fbe 243185be4ee4b28c 550c7dc3d5ffb4e2 \
  72be5d74f27b896f 80deb1fe3b1696b1 9bdc06a725c71235 c19bf174cf692694 \
  e49b69c19ef14ad2 efbe4786384f25e3 0fc19dc68b8cd5b5 240ca1cc77ac9c65 \
  2de92c6f592b0275 4a7484aa6ea6e483 5cb0a9dcbd41fbd4 76f988da831153b5 \
  983e5152ee66dfab a831c66d2db43210 b00327c898fb213f bf597fc7beef0ee4 \
  c6e00bf33da88fc2 d5a79147930aa725 06ca6351e003826f 142929670a0e6e70 \
  27b70a8546d22ffc 2e1b21385c26c926 4d2c6dfc5ac42aed 53380d139d95b3df \
  650a73548baf63de 766a0abb3c77b2a8 81c2c92e47edaee6 92722c851482353b \
  a2bfe8a14cf10364 a81a664bbc423001 c24b8b70d0f89791 c76c51a30654be30 \
  d192e819d6ef5218 d69906245565a910 f40e35855771202a 106aa07032bbd1b8 \
  19a4c116b8d2d0c8 1e376c085141ab53 2748774cdf8eeb99 34b0bcb5e19b48a8 \
  391c0cb3c5c95a63 4ed8aa4ae3418acb 5b9cca4f7763e373 682e6ff3d6b2b8a3 \
  748f82ee5defb2fc 78a5636f43172f60 84c87814a1f0ab72 8cc702081a6439ec \
  90befffa23631e28 a4506cebde82bde9 bef9a3f7b2c67915 c67178f2e372532b \
  ca273eceea26619c d186b8c721c0c207 eada7dd6cde0eb1e f57d4f7fee6ed178 \
  06f067aa72176fba 0a637dc5a2c898a6 113f9804bef90dae 1b710b35131c471b \
  28db77f523047d84 32caab7b40c72493 3c9ebe0a15c9bebc 431d67c49c100d4c \
  4cc5d4becb3e42b6 597f299cfc657e2a 5fcb6fab3ad6faec 6c44198c4a475817
# The initial hash value H0..H7, the same way (shared with sha384.zsh).
data.array.isarray __CRYPTO_HASH_SHA384_IV || data.array.global __CRYPTO_HASH_SHA384_IV
data.array.map __CRYPTO_HASH_SHA384_IV __crypto_hash_sha384_toword cbbb9d5dc1059ed8 629a292a367cd507 9159015a3070dd17 \
  152fecd8f70e5939 67332667ffc00b31 8eb44a8768581511 db0c2e0d64f98fa7 47b5481dbefa4fa4

# rotr(x,n) is "x>>n & M(64-n) | x<<(64-n)" and shr(x,n) is "x>>n & M(64-n)", where M(b) is the
# low-b-bits mask, written here as $(((1<<b)-1)) and expanded once, when this file is sourced.
# Operator precedence does the grouping: + binds tighter than >> <<, then &, then ^, then |.

# Message schedule, i >= 16:  w[i] = s1(w[i-2]) + w[i-7] + s0(w[i-15]) + w[i-16]
#   s0(x) = rotr1 ^ rotr8 ^ shr7     s1(y) = rotr19 ^ rotr61 ^ shr6
__CRYPTO_HASH_SHA384_SCHED="_x=_w[_i-15],_y=_w[_i-2],_w[_i]=_w[_i-16]+_w[_i-7]\
+((_x>>1&$(((1<<63)-1))|_x<<63)^(_x>>8&$(((1<<56)-1))|_x<<56)^_x>>7&$(((1<<57)-1)))\
+((_y>>19&$(((1<<45)-1))|_y<<45)^(_y>>61&$(((1<<3)-1))|_y<<3)^_y>>6&$(((1<<58)-1)))"

# One round:  t = h + S1(e) + Ch(e,f,g) + K[i] + w[i];  new a = t + S0(a) + Maj(a,b,c);  new e = d + t
#   S1(e) = rotr14 ^ rotr18 ^ rotr41     S0(a) = rotr28 ^ rotr34 ^ rotr39
#   Ch = g ^ (e & (f ^ g))               Maj = (a & b) | (c & (a | b))
__CRYPTO_HASH_SHA384_ROUND="_t=_h+__CRYPTO_HASH_SHA384_K[_i]+_w[_i]+(_g^_e&(_f^_g))\
+((_e>>14&$(((1<<50)-1))|_e<<50)^(_e>>18&$(((1<<46)-1))|_e<<46)^(_e>>41&$(((1<<23)-1))|_e<<23)),\
_h=_g,_g=_f,_f=_e,_e=_d+_t,_d=_c,_c=_b,_b=_a,\
_a=_t+(_b&_c|_d&(_b|_c))\
+((_b>>28&$(((1<<36)-1))|_b<<36)^(_b>>34&$(((1<<30)-1))|_b<<30)^(_b>>39&$(((1<<25)-1))|_b<<25)),1"

__crypto_hash_sha384_bytes() { # IN OUT
  data.array.isarray "$2" || return 2
  [[ $# -eq 2 ]] || return 2
  local -n _s384_in=$1 _s384_out=$2
  # every local starts with "_" so that none can shadow the caller's IN or OUT array
  local _i _j _n _o _t _x _y _a _b _c _d _e _f _g _h
  data.array.local _m=("${_s384_in[@]}") _w=()
  data.array.local _H=("${__CRYPTO_HASH_SHA384_IV[@]}")
  # padding: 0x80, zeros up to 16 bytes short of a block, then the bit length as 128 bits
  # (its top 64 bits are always zero here)
  crypto.hash.md_pad _m 128 16 || return 2

  for ((_o = 0, _n = ${#_m[@]}; _o < _n; _o += 128)); do
    ((_a=_H[0], _b=_H[1], _c=_H[2], _d=_H[3], _e=_H[4], _f=_H[5], _g=_H[6], _h=_H[7], 1))
    for ((_i = 0, _j = _o; _i < 16; _i++, _j += 8)); do
      ((_w[_i]=_m[_j]<<56|_m[_j+1]<<48|_m[_j+2]<<40|_m[_j+3]<<32|_m[_j+4]<<24|_m[_j+5]<<16|_m[_j+6]<<8|_m[_j+7],
        __CRYPTO_HASH_SHA384_ROUND))
    done
    for ((; _i < 80; _i++)); do
      ((__CRYPTO_HASH_SHA384_SCHED, __CRYPTO_HASH_SHA384_ROUND))
    done
    ((_H[0]+=_a, _H[1]+=_b, _H[2]+=_c, _H[3]+=_d, _H[4]+=_e, _H[5]+=_f, _H[6]+=_g, _H[7]+=_h, 1))
  done
  data.bytes.fromwords 8 "$2" be "${_H[@]:0:6}"
}
