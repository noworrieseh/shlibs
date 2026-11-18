
# See sha256 for the contract.  bash 4.3+: pure bash (no external tools), first taken from bashcurl's
# bash_crypto.sh and then rewritten for speed; byte arrays are passed by name (namerefs).
# Written for bash 4.3+: an older bash runs the portable default instead.
#if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/crypto/hash/sha256"; return; fi
if shlibs.bashbefore 4 3; then return 1; fi

shlibs.import crypto.util data.bytes.fromhex data.bytes.tohex

# ---------------------------------------------------------------------------
# SHA-256
# ---------------------------------------------------------------------------

# Performance notes (see DESIGN.md): a whole round is ONE arithmetic command.  Words are kept
# masked to 32 bits inside bash's 64-bit integers, and a rotation is done by doubling the word
# (X = x | x<<32): then rotr(x,n) is the low 32 bits of X>>n, so the three rotations of a sigma
# share one mask.  The masks are expanded to literals once, when this file is sourced.
# Operator precedence does the grouping: + binds tighter than >> <<, then &, then ^, then |.
# Each arithmetic command ends in ",1": a "((...))" whose value is 0 has status 1, which would
# end a script running under set -e.

__CRYPTO_HASH_SHA256_K=(
  0x428a2f98 0x71374491 0xb5c0fbcf 0xe9b5dba5 0x3956c25b 0x59f111f1 0x923f82a4 0xab1c5ed5
  0xd807aa98 0x12835b01 0x243185be 0x550c7dc3 0x72be5d74 0x80deb1fe 0x9bdc06a7 0xc19bf174
  0xe49b69c1 0xefbe4786 0x0fc19dc6 0x240ca1cc 0x2de92c6f 0x4a7484aa 0x5cb0a9dc 0x76f988da
  0x983e5152 0xa831c66d 0xb00327c8 0xbf597fc7 0xc6e00bf3 0xd5a79147 0x06ca6351 0x14292967
  0x27b70a85 0x2e1b2138 0x4d2c6dfc 0x53380d13 0x650a7354 0x766a0abb 0x81c2c92e 0x92722c85
  0xa2bfe8a1 0xa81a664b 0xc24b8b70 0xc76c51a3 0xd192e819 0xd6990624 0xf40e3585 0x106aa070
  0x19a4c116 0x1e376c08 0x2748774c 0x34b0bcb5 0x391c0cb3 0x4ed8aa4a 0x5b9cca4f 0x682e6ff3
  0x748f82ee 0x78a5636f 0x84c87814 0x8cc70208 0x90befffa 0xa4506ceb 0xbef9a3f7 0xc67178f2
)

# Message schedule, i >= 16:  w[i] = s1(w[i-2]) + w[i-7] + s0(w[i-15]) + w[i-16]
#   s0(x) = rotr7 ^ rotr18 ^ shr3     s1(y) = rotr17 ^ rotr19 ^ shr10
__CRYPTO_HASH_SHA256_SCHED="_x=_w[_i-15],_y=_w[_i-2],_X=_x|_x<<32,_Y=_y|_y<<32,\
_w[_i]=_w[_i-16]+_w[_i-7]+((_X>>7^_X>>18)&$((0xffffffff))^_x>>3)+((_Y>>17^_Y>>19)&$((0xffffffff))^_y>>10)&$((0xffffffff))"

# One round:  t = h + S1(e) + Ch(e,f,g) + K[i] + w[i];  new a = t + S0(a) + Maj(a,b,c);  new e = d + t
#   S1(e) = rotr6 ^ rotr11 ^ rotr25     S0(a) = rotr2 ^ rotr13 ^ rotr22
#   Ch = g ^ (e & (f ^ g))              Maj = (a & b) | (c & (a | b))
# (S0 and Maj are computed after the registers have moved down, so they read b, c, d.)
__CRYPTO_HASH_SHA256_ROUND="_X=_e|_e<<32,\
_t=_h+__CRYPTO_HASH_SHA256_K[_i]+_w[_i]+(_g^_e&(_f^_g))+((_X>>6^_X>>11^_X>>25)&$((0xffffffff))),\
_h=_g,_g=_f,_f=_e,_e=_d+_t&$((0xffffffff)),_d=_c,_c=_b,_b=_a,_X=_b|_b<<32,\
_a=_t+(_b&_c|_d&(_b|_c))+((_X>>2^_X>>13^_X>>22)&$((0xffffffff)))&$((0xffffffff)),1"

__crypto_hash_sha256() { # IN OUT
  [[ $# -eq 2 ]] || return 2
  local -n _s_in=$1 _s_out=$2
  # every local starts with "_" so that none can shadow the caller's IN or OUT array
  local _i _j _n _o _t _x _y _X _Y _a _b _c _d _e _f _g _h
  local -a _m=("${_s_in[@]}") _w=()
  local -a _H=(0x6a09e667 0xbb67ae85 0x3c6ef372 0xa54ff53a 0x510e527f 0x9b05688c 0x1f83d9ab 0x5be0cd19)
  # padding: 0x80, zeros up to 8 bytes short of a block, then the bit length as 64 bits
  _n=$(( ${#_m[@]} * 8 ))
  _m+=(128)
  while (( ${#_m[@]} % 64 != 56 )); do _m+=(0); done
  for ((_i = 56; _i >= 0; _i -= 8)); do _m+=("$(( _n >> _i & 255 ))"); done

  for ((_o = 0, _n = ${#_m[@]}; _o < _n; _o += 64)); do
    ((_a=_H[0], _b=_H[1], _c=_H[2], _d=_H[3], _e=_H[4], _f=_H[5], _g=_H[6], _h=_H[7], 1))
    for ((_i = 0, _j = _o; _i < 16; _i++, _j += 4)); do
      ((_w[_i]=_m[_j]<<24|_m[_j+1]<<16|_m[_j+2]<<8|_m[_j+3], __CRYPTO_HASH_SHA256_ROUND))
    done
    for ((; _i < 64; _i++)); do
      ((__CRYPTO_HASH_SHA256_SCHED, __CRYPTO_HASH_SHA256_ROUND))
    done
    ((_H[0]=_H[0]+_a&0xffffffff, _H[1]=_H[1]+_b&0xffffffff, _H[2]=_H[2]+_c&0xffffffff, _H[3]=_H[3]+_d&0xffffffff,
      _H[4]=_H[4]+_e&0xffffffff, _H[5]=_H[5]+_f&0xffffffff, _H[6]=_H[6]+_g&0xffffffff, _H[7]=_H[7]+_h&0xffffffff, 1))
  done
  _s_out=()
  for ((_i = 0; _i < 8; _i++)); do
    _s_out+=("$(( _H[_i] >> 24 ))" "$(( _H[_i] >> 16 & 255 ))" "$(( _H[_i] >> 8 & 255 ))" "$(( _H[_i] & 255 ))")
  done
}

__crypto_hash_sha256hex() { # HEX [OUT]
  local -a _sin _sout
  data.bytes.fromhex "$1" _sin
  __crypto_hash_sha256 _sin _sout
  if [[ -n ${2:-} ]]; then
    data.bytes.tohex _sout "$2"
  else
    local _shex; data.bytes.tohex _sout _shex; printf '%s' "$_shex"
  fi
}
