
# See sha384 for the contract.  bash 4.3+: pure bash (no external tools), first taken from bashcurl's
# bash_crypto.sh and then rewritten for speed; byte arrays are passed by name (namerefs).
# Written for bash 4.3+: an older bash runs the portable default instead.
#if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/crypto/hash/sha384"; return; fi
if shlibs.bashbefore 4 3; then return 1; fi

shlibs.import crypto.util

# ---------------------------------------------------------------------------
# SHA-384 (SHA-512 compression with the SHA-384 IV and 384-bit output)
# ---------------------------------------------------------------------------

# Performance notes (see DESIGN.md): bash arithmetic is 64-bit, so each SHA-512 word is one integer
# (additions wrap mod 2^64 by themselves; ">>" is an arithmetic shift, so every right shift is
# masked).  A whole round is ONE arithmetic command with no function calls, and the round
# constants are integers, not hex strings sliced on every round.
# Each arithmetic command ends in ",1": a "((...))" whose value is 0 has status 1, which would
# end a script running under set -e.

# Round constants K[0..79] as integers (those above 2^63 wrap to negative, which is the same bits).
__CRYPTO_HASH_SHA384_K=(
  $((0x428a2f98d728ae22)) $((0x7137449123ef65cd)) $((0xb5c0fbcfec4d3b2f)) $((0xe9b5dba58189dbbc))
  $((0x3956c25bf348b538)) $((0x59f111f1b605d019)) $((0x923f82a4af194f9b)) $((0xab1c5ed5da6d8118))
  $((0xd807aa98a3030242)) $((0x12835b0145706fbe)) $((0x243185be4ee4b28c)) $((0x550c7dc3d5ffb4e2))
  $((0x72be5d74f27b896f)) $((0x80deb1fe3b1696b1)) $((0x9bdc06a725c71235)) $((0xc19bf174cf692694))
  $((0xe49b69c19ef14ad2)) $((0xefbe4786384f25e3)) $((0x0fc19dc68b8cd5b5)) $((0x240ca1cc77ac9c65))
  $((0x2de92c6f592b0275)) $((0x4a7484aa6ea6e483)) $((0x5cb0a9dcbd41fbd4)) $((0x76f988da831153b5))
  $((0x983e5152ee66dfab)) $((0xa831c66d2db43210)) $((0xb00327c898fb213f)) $((0xbf597fc7beef0ee4))
  $((0xc6e00bf33da88fc2)) $((0xd5a79147930aa725)) $((0x06ca6351e003826f)) $((0x142929670a0e6e70))
  $((0x27b70a8546d22ffc)) $((0x2e1b21385c26c926)) $((0x4d2c6dfc5ac42aed)) $((0x53380d139d95b3df))
  $((0x650a73548baf63de)) $((0x766a0abb3c77b2a8)) $((0x81c2c92e47edaee6)) $((0x92722c851482353b))
  $((0xa2bfe8a14cf10364)) $((0xa81a664bbc423001)) $((0xc24b8b70d0f89791)) $((0xc76c51a30654be30))
  $((0xd192e819d6ef5218)) $((0xd69906245565a910)) $((0xf40e35855771202a)) $((0x106aa07032bbd1b8))
  $((0x19a4c116b8d2d0c8)) $((0x1e376c085141ab53)) $((0x2748774cdf8eeb99)) $((0x34b0bcb5e19b48a8))
  $((0x391c0cb3c5c95a63)) $((0x4ed8aa4ae3418acb)) $((0x5b9cca4f7763e373)) $((0x682e6ff3d6b2b8a3))
  $((0x748f82ee5defb2fc)) $((0x78a5636f43172f60)) $((0x84c87814a1f0ab72)) $((0x8cc702081a6439ec))
  $((0x90befffa23631e28)) $((0xa4506cebde82bde9)) $((0xbef9a3f7b2c67915)) $((0xc67178f2e372532b))
  $((0xca273eceea26619c)) $((0xd186b8c721c0c207)) $((0xeada7dd6cde0eb1e)) $((0xf57d4f7fee6ed178))
  $((0x06f067aa72176fba)) $((0x0a637dc5a2c898a6)) $((0x113f9804bef90dae)) $((0x1b710b35131c471b))
  $((0x28db77f523047d84)) $((0x32caab7b40c72493)) $((0x3c9ebe0a15c9bebc)) $((0x431d67c49c100d4c))
  $((0x4cc5d4becb3e42b6)) $((0x597f299cfc657e2a)) $((0x5fcb6fab3ad6faec)) $((0x6c44198c4a475817))
)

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

__crypto_hash_sha384() { # IN OUT
  [[ $# -eq 2 ]] || return 2
  local -n _s384_in=$1 _s384_out=$2
  # every local starts with "_" so that none can shadow the caller's IN or OUT array
  local _i _j _n _o _t _x _y _a _b _c _d _e _f _g _h
  local -a _m=("${_s384_in[@]}") _w=()
  local -a _H=(0xcbbb9d5dc1059ed8 0x629a292a367cd507 0x9159015a3070dd17 0x152fecd8f70e5939
               0x67332667ffc00b31 0x8eb44a8768581511 0xdb0c2e0d64f98fa7 0x47b5481dbefa4fa4)
  # padding: 0x80, zeros up to 16 bytes short of a block, then the bit length as 128 bits
  # (its top 64 bits are always zero here)
  _n=$(( ${#_m[@]} * 8 ))
  _m+=(128)
  while (( ${#_m[@]} % 128 != 112 )); do _m+=(0); done
  _m+=(0 0 0 0 0 0 0 0)
  for ((_i = 56; _i >= 0; _i -= 8)); do _m+=("$(( _n >> _i & 255 ))"); done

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
  _s384_out=()
  for ((_i = 0; _i < 6; _i++)); do
    for ((_j = 56; _j >= 0; _j -= 8)); do _s384_out+=("$(( _H[_i] >> _j & 255 ))"); done
  done
}
