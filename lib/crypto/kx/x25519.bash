# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# See x25519 for the contract.  bash 4.3+: pure bash (no external tools); byte arrays are passed by
# name (namerefs).  First taken from bashcurl's bash_crypto.sh, then rewritten for speed.
# Every bash: 3.2 to 4.2 run the versions of the nameref functions at the end of this file.

shlibs.import crypto.util data.bytes.fromwords

# ---------------------------------------------------------------------------
# X25519 (RFC 7748): Montgomery ladder over GF(2^255-19)
# ---------------------------------------------------------------------------
#
# Performance design (see DESIGN.md):
#
# - A field element is ten limbs of alternately 26 and 25 bits (radix 2^25.5, the "ref10" layout of
#   the reference implementations): limb i has weight 2^ceil(25.5*i).  With signed 64-bit shell
#   arithmetic that is the fewest limbs whose products cannot overflow: a multiplication is 100
#   limb products, against 256 for sixteen 16-bit limbs.
# - Each limb is its own scalar variable (_p0.._p9), not an array element, and a field operation is
#   one arithmetic expression over them.  The expressions are generated once (first call) from four
#   templates, by replacing the placeholders F, G (operands) and H (result) with variable prefixes.
# - One ladder step (18 field operations) is then a SINGLE arithmetic command with no function
#   calls and no loops.  There are two copies of the step, with the roles of the two points
#   exchanged, which replaces the conditional swap.
# - Additions and subtractions do not carry; a multiplication or squaring carries once, with
#   floor (arithmetic-shift) carries, so limbs may be slightly out of range or negative in between.
#   Bounds: a carried element has even limbs < 2^26 and odd limbs < 2^25 + 2^16 in size; every
#   product operand is at most one addition or subtraction of two carried elements (< 2^27 and
#   < 2^26); the largest sum of ten products is then below 10 * 2^58.3 < 2^63.
# - Every expression ends in ",1" so the command's status is 0 whatever the last limb is
#   (a "((...))" whose value is 0 has status 1, which would end a script running under set -e).
#
# Not constant time (see DESIGN.md).

__CRYPTO_KX_X25519_STEP=()   # [0], [1]: the ladder step for a scalar bit of 0, 1; empty until first use
__CRYPTO_KX_X25519_INV=()    # the inversion: expressions, and how many times to run each
__CRYPTO_KX_X25519_INVN=()
__CRYPTO_KX_X25519_VARS=()   # names of all the limb and temporary variables (made local in a call)

# __crypto_kx_x25519_op TEMPLATE H [F [G]]   append TEMPLATE, specialised, to __crypto_kx_x25519_e
__crypto_kx_x25519_op() {
  local s=${1//H/$2}
  s=${s//F/${3:-}}
  __crypto_kx_x25519_e+=${s//G/${4:-}},
}

__crypto_kx_x25519_init() {
  local i j k t m26=$(( (1 << 26) - 1 )) m25=$(( (1 << 25) - 1 ))
  local add= sub= cpy= carry= store= mul= sq= m24=

  # carry the accumulators _tt0.._tt9 once (the carry out of limb 9 wraps to limb 0 times 19,
  # as 2^255 = 19 mod p), then store them in H
  for ((i = 0; i < 9; i++)); do
    if ((i & 1)); then carry+="_tt$((i + 1))+=_tt$i>>25,_tt$i&=$m25,"
    else carry+="_tt$((i + 1))+=_tt$i>>26,_tt$i&=$m26,"; fi
  done
  carry+="_tt0+=19*(_tt9>>25),_tt9&=$m25,_tt1+=_tt0>>26,_tt0&=$m26"
  for ((i = 0; i < 10; i++)); do
    add+=",H$i=F$i+G$i"; sub+=",H$i=F$i-G$i"; cpy+=",H$i=F$i"; store+=",H$i=_tt$i"
    m24+="_tt$i=G$i+121665*F$i,"                 # H = G + a24*F, a24 = 121665
  done
  add=${add#,} sub=${sub#,} cpy=${cpy#,} m24+=$carry$store

  # H = F*G.  Limb product F[i]*G[j] goes to limb (i+j) mod 10, times 2 when i and j are both odd
  # (their weights are half a bit too high), times 19 when i+j >= 10.  _ff = 2*F, _gg = 19*G.
  for ((i = 1; i < 10; i++)); do
    mul+="_gg$i=19*G$i,"
    ((i & 1)) && mul+="_ff$i=2*F$i,"
  done
  for ((k = 0; k < 10; k++)); do
    t=
    for ((i = 0; i < 10; i++)); do
      j=$(( (k - i + 10) % 10 ))
      if ((i & 1 && j & 1)); then t+="+_ff$i*"; else t+="+F$i*"; fi
      if ((i + j >= 10)); then t+="_gg$j"; else t+="G$j"; fi
    done
    mul+="_tt$k=${t#+},"
  done
  mul+=$carry$store

  # H = F*F: the same sum with each product of two different limbs taken once, doubled.
  # _ff = 2*F, _gg = 19*F, _hh = 38*F.
  for ((i = 0; i < 10; i++)); do
    sq+="_ff$i=2*F$i,"
    ((i >= 5)) && sq+="_gg$i=19*F$i,"
    ((i >= 5 && i & 1)) && sq+="_hh$i=38*F$i,"
  done
  for ((k = 0; k < 10; k++)); do
    t=
    for ((i = 0; i < 10; i++)); do
      for ((j = i; j < 10; j++)); do
        (( (i + j) % 10 == k )) || continue
        if ((i == j)); then
          if ((i < 5)); then if ((i & 1)); then t+="+_ff$i*F$i"; else t+="+F$i*F$i"; fi
          elif ((i & 1)); then t+="+F$i*_hh$i"; else t+="+F$i*_gg$i"; fi
        elif ((i & 1 && j & 1)); then
          if ((i + j >= 10)); then t+="+_ff$i*_hh$j"; else t+="+_ff$i*_ff$j"; fi
        elif ((i + j >= 10)); then t+="+_ff$i*_gg$j"
        else t+="+_ff$i*F$j"; fi
      done
    done
    sq+="_tt$k=${t#+},"
  done
  sq+=$carry$store

  # Variables: _u = x1 (the input point); _p,_q = x2,z2; _r,_s = x3,z3; the rest are temporaries.
  # One ladder step for the points (X:Z), which is doubled, and (U:V), which becomes their sum:
  local __crypto_kx_x25519_e X Z U V
  for k in 0 1; do
    if ((k)); then X=_r Z=_s U=_p V=_q; else X=_p Z=_q U=_r V=_s; fi
    __crypto_kx_x25519_e=
    __crypto_kx_x25519_op "$add" _a "$X" "$Z"     # a  = x2 + z2
    __crypto_kx_x25519_op "$sub" _b "$X" "$Z"     # b  = x2 - z2
    __crypto_kx_x25519_op "$sq"  _k _a            # aa = a^2
    __crypto_kx_x25519_op "$sq"  _l _b            # bb = b^2
    __crypto_kx_x25519_op "$sub" _e _k _l         # e  = aa - bb
    __crypto_kx_x25519_op "$add" _c "$U" "$V"     # c  = x3 + z3
    __crypto_kx_x25519_op "$sub" _d "$U" "$V"     # d  = x3 - z3
    __crypto_kx_x25519_op "$mul" _m _d _a         # da = d * a
    __crypto_kx_x25519_op "$mul" _n _c _b         # cb = c * b
    __crypto_kx_x25519_op "$add" _o _m _n
    __crypto_kx_x25519_op "$sq"  "$U" _o          # x3 = (da + cb)^2
    __crypto_kx_x25519_op "$sub" _o _m _n
    __crypto_kx_x25519_op "$sq"  _o _o
    __crypto_kx_x25519_op "$mul" "$V" _u _o       # z3 = x1 * (da - cb)^2
    __crypto_kx_x25519_op "$mul" "$X" _k _l       # x2 = aa * bb
    __crypto_kx_x25519_op "$m24" _o _e _k
    __crypto_kx_x25519_op "$mul" "$Z" _e _o       # z2 = e * (aa + a24*e)
    __CRYPTO_KX_X25519_STEP[k]=${__crypto_kx_x25519_e}1
  done

  # _o = 1/_q = _q^(p-2), p-2 = 2^255 - 21: the usual addition chain, 254 squarings and 11
  # multiplications.  "z_N_0" below means _q^(2^N - 1).  Each line: COUNT TEMPLATE H F G.
  while read -r k t X Z U; do
    __crypto_kx_x25519_e=
    case $t in mul) t=$mul ;; sq) t=$sq ;; esac
    __crypto_kx_x25519_op "$t" "$X" "$Z" "$U"
    __CRYPTO_KX_X25519_INV+=("${__crypto_kx_x25519_e}1"); __CRYPTO_KX_X25519_INVN+=("$k")
  done <<'CHAIN'
1   sq  _a _q
1   sq  _o _a
1   sq  _o _o
1   mul _b _o _q
1   mul _c _b _a
1   sq  _o _c
1   mul _d _o _b
1   sq  _o _d
4   sq  _o _o
1   mul _e _o _d
1   sq  _o _e
9   sq  _o _o
1   mul _k _o _e
1   sq  _o _k
19  sq  _o _o
1   mul _o _o _k
10  sq  _o _o
1   mul _l _o _e
1   sq  _o _l
49  sq  _o _o
1   mul _m _o _l
1   sq  _o _m
99  sq  _o _o
1   mul _o _o _m
50  sq  _o _o
1   mul _o _o _l
5   sq  _o _o
1   mul _o _o _c
1   mul _o _p _o
CHAIN
  #  _a = z^2; _b = z^9; _c = z^11; _d = z_5_0; _e = z_10_0; _k = z_20_0; _l = z_50_0; _m = z_100_0;
  #  then z_200_0, z_250_0, z^(2^255-21); the last line is the result x2 * (1/z2).

  for t in a b c d e k l m n o p q r s u tt ff gg hh; do
    for ((i = 0; i < 10; i++)); do __CRYPTO_KX_X25519_VARS+=("_$t$i"); done
  done
}

__crypto_kx_x25519() { # SCALAR U OUT
  data.array.isarray "$3" || return 2
  [[ $# -eq 3 ]] || return 2
  [[ -n ${__CRYPTO_KX_X25519_STEP[0]:-} ]] || __crypto_kx_x25519_init
  local -n _x_k=$1 _x_u=$2 _x_out=$3
  local "${__CRYPTO_KX_X25519_VARS[@]}"
  local _x_t _x_i _x_e _x_w
  local -a _x_s=("${_x_k[@]}") _x_b=("${_x_u[@]}")
  local _x_e0=${__CRYPTO_KX_X25519_STEP[0]} _x_e1=${__CRYPTO_KX_X25519_STEP[1]}

  # the point's u coordinate, little-endian bytes -> limbs (bit 255 is ignored; a value >= p needs
  # no reduction here).  Limb i starts at bit ceil(25.5*i); four bytes always cover it.
  ((_u0=(_x_b[0]|_x_b[1]<<8|_x_b[2]<<16|_x_b[3]<<24)&67108863,
    _u1=(_x_b[3]|_x_b[4]<<8|_x_b[5]<<16|_x_b[6]<<24)>>2&33554431,
    _u2=(_x_b[6]|_x_b[7]<<8|_x_b[8]<<16|_x_b[9]<<24)>>3&67108863,
    _u3=(_x_b[9]|_x_b[10]<<8|_x_b[11]<<16|_x_b[12]<<24)>>5&33554431,
    _u4=(_x_b[12]|_x_b[13]<<8|_x_b[14]<<16|_x_b[15]<<24)>>6&67108863,
    _u5=(_x_b[16]|_x_b[17]<<8|_x_b[18]<<16|_x_b[19]<<24)&33554431,
    _u6=(_x_b[19]|_x_b[20]<<8|_x_b[21]<<16|_x_b[22]<<24)>>1&67108863,
    _u7=(_x_b[22]|_x_b[23]<<8|_x_b[24]<<16|_x_b[25]<<24)>>3&33554431,
    _u8=(_x_b[25]|_x_b[26]<<8|_x_b[27]<<16|_x_b[28]<<24)>>4&67108863,
    _u9=(_x_b[28]|_x_b[29]<<8|_x_b[30]<<16|_x_b[31]<<24)>>6&33554431,
    _x_s[0]&=248, _x_s[31]=_x_s[31]&127|64, 1))

  # (x2:z2) = (1:0), (x3:z3) = (x1:1)
  ((_p0=1,_p1=_p2=_p3=_p4=_p5=_p6=_p7=_p8=_p9=0,
    _q0=_q1=_q2=_q3=_q4=_q5=_q6=_q7=_q8=_q9=0,
    _r0=_u0,_r1=_u1,_r2=_u2,_r3=_u3,_r4=_u4,_r5=_u5,_r6=_u6,_r7=_u7,_r8=_u8,_r9=_u9,
    _s0=1,_s1=_s2=_s3=_s4=_s5=_s6=_s7=_s8=_s9=0, 1))

  # The ladder.  The reference algorithm swaps the two points when the scalar bit differs from
  # the previous one, which leaves them exchanged exactly while the current bit is 1; so nothing
  # is swapped here and the step with the roles exchanged runs for a 1 bit.
  for ((_x_t = 254; _x_t >= 0; _x_t--)); do
    if ((_x_s[_x_t >> 3] >> (_x_t & 7) & 1)); then ((_x_e1)); else ((_x_e0)); fi
  done

  # _o = x2 / z2
  for _x_i in "${!__CRYPTO_KX_X25519_INV[@]}"; do
    _x_e=${__CRYPTO_KX_X25519_INV[_x_i]}
    for ((_x_t = __CRYPTO_KX_X25519_INVN[_x_i]; _x_t > 0; _x_t--)); do ((_x_e)); done
  done

  # Reduce _o to its one representative in [0, p): _x_t becomes 1 when _o >= p (0 otherwise,
  # -1 when negative), then p*_x_t is subtracted by adding 19*_x_t and dropping bit 255.
  ((_x_t=19*_o9+16777216>>25,
    _x_t=_o0+_x_t>>26, _x_t=_o1+_x_t>>25, _x_t=_o2+_x_t>>26, _x_t=_o3+_x_t>>25, _x_t=_o4+_x_t>>26,
    _x_t=_o5+_x_t>>25, _x_t=_o6+_x_t>>26, _x_t=_o7+_x_t>>25, _x_t=_o8+_x_t>>26, _x_t=_o9+_x_t>>25,
    _o0+=19*_x_t,
    _o1+=_o0>>26, _o0&=67108863, _o2+=_o1>>25, _o1&=33554431, _o3+=_o2>>26, _o2&=67108863,
    _o4+=_o3>>25, _o3&=33554431, _o5+=_o4>>26, _o4&=67108863, _o6+=_o5>>25, _o5&=33554431,
    _o7+=_o6>>26, _o6&=67108863, _o8+=_o7>>25, _o7&=33554431, _o9+=_o8>>26, _o8&=67108863,
    _o9&=33554431, 1))

  # limbs -> four 64-bit words (bits shifted out at the top are meant to go) -> 32 bytes
  data.bytes.fromwords 8 "$3" le \
    "$((_o0 | _o1 << 26 | _o2 << 51))" "$((_o2 >> 13 | _o3 << 13 | _o4 << 38))" \
    "$((_o5 | _o6 << 25 | _o7 << 51))" "$((_o7 >> 13 | _o8 << 12 | _o9 << 38))"
}

# ---------------------------------------------------------------------------
# bash 3.2 to 4.2 have no namerefs: the functions above that take arrays by name with "local -n"
# are defined again here, copying the arrays with eval (as the former bash 3.2 default did).
# Everything else in this file is shared by every bash.
# ---------------------------------------------------------------------------
# (imported in a command of its own: an alias expands only in code read after it)
if shlibs.bashbefore 4 3; then
shlibs.import data.array.isarray
shlibs.import crypto.util data.bytes.valid data.bytes.fromwords
fi
if shlibs.bashbefore 4 3; then

__crypto_kx_x25519() {
    data.array.isarray "$3" || return 2
  [ $# -eq 3 ] || return 2
  [ -n "${__CRYPTO_KX_X25519_STEP[0]:-}" ] || __crypto_kx_x25519_init
  local _x_k_b _x_u_b
  data.bytes.valid "$1" _x_k_b || return 2
  data.bytes.valid "$2" _x_u_b || return 2
  shlibs.isvarname "$3" || return 2

  local -a _x_s=($_x_k_b) _x_b=($_x_u_b)
  [ ${#_x_s[@]} -eq 32 ] || return 2
  [ ${#_x_b[@]} -eq 32 ] || return 2

  local "${__CRYPTO_KX_X25519_VARS[@]}"
  local _x_t _x_i _x_e
  local _x_e0=${__CRYPTO_KX_X25519_STEP[0]} _x_e1=${__CRYPTO_KX_X25519_STEP[1]}

  ((_u0=(_x_b[0]|_x_b[1]<<8|_x_b[2]<<16|_x_b[3]<<24)&67108863,
    _u1=(_x_b[3]|_x_b[4]<<8|_x_b[5]<<16|_x_b[6]<<24)>>2&33554431,
    _u2=(_x_b[6]|_x_b[7]<<8|_x_b[8]<<16|_x_b[9]<<24)>>3&67108863,
    _u3=(_x_b[9]|_x_b[10]<<8|_x_b[11]<<16|_x_b[12]<<24)>>5&33554431,
    _u4=(_x_b[12]|_x_b[13]<<8|_x_b[14]<<16|_x_b[15]<<24)>>6&67108863,
    _u5=(_x_b[16]|_x_b[17]<<8|_x_b[18]<<16|_x_b[19]<<24)&33554431,
    _u6=(_x_b[19]|_x_b[20]<<8|_x_b[21]<<16|_x_b[22]<<24)>>1&67108863,
    _u7=(_x_b[22]|_x_b[23]<<8|_x_b[24]<<16|_x_b[25]<<24)>>3&33554431,
    _u8=(_x_b[25]|_x_b[26]<<8|_x_b[27]<<16|_x_b[28]<<24)>>4&67108863,
    _u9=(_x_b[28]|_x_b[29]<<8|_x_b[30]<<16|_x_b[31]<<24)>>6&33554431,
    _x_s[0]&=248, _x_s[31]=_x_s[31]&127|64, 1))

  ((_p0=1,_p1=_p2=_p3=_p4=_p5=_p6=_p7=_p8=_p9=0,
    _q0=_q1=_q2=_q3=_q4=_q5=_q6=_q7=_q8=_q9=0,
    _r0=_u0,_r1=_u1,_r2=_u2,_r3=_u3,_r4=_u4,_r5=_u5,_r6=_u6,_r7=_u7,_r8=_u8,_r9=_u9,
    _s0=1,_s1=_s2=_s3=_s4=_s5=_s6=_s7=_s8=_s9=0, 1))

  for ((_x_t = 254; _x_t >= 0; _x_t--)); do
    if ((_x_s[_x_t >> 3] >> (_x_t & 7) & 1)); then ((_x_e1)); else ((_x_e0)); fi
  done

  for ((_x_i = 0; _x_i < ${#__CRYPTO_KX_X25519_INV[@]}; _x_i++)); do
    _x_e=${__CRYPTO_KX_X25519_INV[_x_i]}
    for ((_x_t = __CRYPTO_KX_X25519_INVN[_x_i]; _x_t > 0; _x_t--)); do ((_x_e)); done
  done

  ((_x_t=19*_o9+16777216>>25,
    _x_t=_o0+_x_t>>26, _x_t=_o1+_x_t>>25, _x_t=_o2+_x_t>>26, _x_t=_o3+_x_t>>25, _x_t=_o4+_x_t>>26,
    _x_t=_o5+_x_t>>25, _x_t=_o6+_x_t>>26, _x_t=_o7+_x_t>>25, _x_t=_o8+_x_t>>26, _x_t=_o9+_x_t>>25,
    _o0+=19*_x_t,
    _o1+=_o0>>26, _o0&=67108863, _o2+=_o1>>25, _o1&=33554431, _o3+=_o2>>26, _o2&=67108863,
    _o4+=_o3>>25, _o3&=33554431, _o5+=_o4>>26, _o4&=67108863, _o6+=_o5>>25, _o5&=33554431,
    _o7+=_o6>>26, _o6&=67108863, _o8+=_o7>>25, _o7&=33554431, _o9+=_o8>>26, _o8&=67108863,
    _o9&=33554431, 1))

  data.bytes.fromwords 8 "$3" le \
    "$((_o0 | _o1 << 26 | _o2 << 51))" "$((_o2 >> 13 | _o3 << 13 | _o4 << 38))" \
    "$((_o5 | _o6 << 25 | _o7 << 51))" "$((_o7 >> 13 | _o8 << 12 | _o9 << 38))"
}
fi
