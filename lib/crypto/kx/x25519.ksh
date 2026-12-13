# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.base

shlibs.import data.array.fill

# See x25519, whose ladder, templates (__crypto_kx_x25519_op) and inversion chain this keeps.  ksh93's
# arithmetic is exact only below 2^53 (lib/m/DESIGN.md "ksh93: 53-bit arithmetic"), and the default's
# 25.5-bit limbs make products of 2^57.  Here a field element is fifteen 17-bit limbs (255 = 15 * 17,
# so every limb is the same width and the carry out of the top limb wraps to limb 0 times 19): a
# product limb sums fifteen products of two unreduced limbs (below 2^18 after an add or a sub), times
# at most 2 * 19, which stays below 2^46.
__crypto_kx_x25519_init() {
  data.array.isarray __CRYPTO_KX_X25519_INV || data.array.global __CRYPTO_KX_X25519_INV   # module state
  data.array.isarray __CRYPTO_KX_X25519_INVN || data.array.global __CRYPTO_KX_X25519_INVN   # module state
  local i j k t c X Z U V m17=131071 n=15
  local add= sub= cpy= carry= store= mul= sq= m24=

  # Carry the accumulators _tt0.._tt14 once; the carry out of limb 14 wraps to limb 0 times 19.
  i=0
  while [ "$i" -lt 14 ]; do
    carry="${carry}_tt$((i + 1))=\$((_tt$((i + 1)) + (_tt$i >> 17)));_tt$i=\$((_tt$i & $m17));"
    i=$((i + 1))
  done
  carry="${carry}_tt0=\$((_tt0 + 19 * (_tt14 >> 17)));_tt14=\$((_tt14 & $m17));_tt1=\$((_tt1 + (_tt0 >> 17)));_tt0=\$((_tt0 & $m17));"

  i=0
  while [ "$i" -lt "$n" ]; do
    add="${add}@H@$i=\$((@F@$i + @G@$i));"
    sub="${sub}@H@$i=\$((@F@$i - @G@$i));"
    cpy="${cpy}@H@$i=\$((@F@$i));"
    store="${store}@H@$i=\$((_tt$i));"
    m24="${m24}_tt$i=\$((@G@$i + 121665 * @F@$i));"
    i=$((i + 1))
  done
  m24=$m24$carry$store

  # H = F*G: F[i]*G[j] goes to limb (i+j) mod 15, times 19 when i+j >= 15.  _gg = 19*G.
  i=1
  while [ "$i" -lt "$n" ]; do
    mul="${mul}_gg$i=\$((19 * @G@$i));"
    i=$((i + 1))
  done
  k=0
  while [ "$k" -lt "$n" ]; do
    t=
    i=0
    while [ "$i" -lt "$n" ]; do
      j=$(( (k - i + n) % n ))
      if [ $((i + j)) -ge "$n" ]; then t="${t}+@F@$i*_gg$j"; else t="${t}+@F@$i*@G@$j"; fi
      i=$((i + 1))
    done
    mul="${mul}_tt$k=\$((${t#+}));"
    k=$((k + 1))
  done
  mul=$mul$carry$store

  # H = F*F: each product of two different limbs once, times 2, and times 19 when it wraps.
  k=0
  while [ "$k" -lt "$n" ]; do
    t=
    i=0
    while [ "$i" -lt "$n" ]; do
      j=$i
      while [ "$j" -lt "$n" ]; do
        if [ $(( (i + j) % n )) -eq "$k" ]; then
          c=1
          [ "$i" -eq "$j" ] || c=2
          [ $((i + j)) -lt "$n" ] || c=$((c * 19))
          if [ "$c" -eq 1 ]; then t="${t}+@F@$i*@F@$j"; else t="${t}+$c*@F@$i*@F@$j"; fi
        fi
        j=$((j + 1))
      done
      i=$((i + 1))
    done
    sq="${sq}_tt$k=\$((${t#+}));"
    k=$((k + 1))
  done
  sq=$sq$carry$store

  # The ladder step, as in the default.  _u = x1; _p,_q = x2,z2; _r,_s = x3,z3.
  k=0
  while [ "$k" -lt 2 ]; do
    if [ "$k" -eq 1 ]; then X=_r Z=_s U=_p V=_q; else X=_p Z=_q U=_r V=_s; fi
    __crypto_kx_x25519_e=
    __crypto_kx_x25519_op "$add" _a "$X" "$Z"
    __crypto_kx_x25519_op "$sub" _b "$X" "$Z"
    __crypto_kx_x25519_op "$sq"  _k _a
    __crypto_kx_x25519_op "$sq"  _l _b
    __crypto_kx_x25519_op "$sub" _e _k _l
    __crypto_kx_x25519_op "$add" _c "$U" "$V"
    __crypto_kx_x25519_op "$sub" _d "$U" "$V"
    __crypto_kx_x25519_op "$mul" _m _d _a
    __crypto_kx_x25519_op "$mul" _n _c _b
    __crypto_kx_x25519_op "$add" _o _m _n
    __crypto_kx_x25519_op "$sq"  "$U" _o
    __crypto_kx_x25519_op "$sub" _o _m _n
    __crypto_kx_x25519_op "$sq"  _o _o
    __crypto_kx_x25519_op "$mul" "$V" _u _o
    __crypto_kx_x25519_op "$mul" "$X" _k _l
    __crypto_kx_x25519_op "$m24" _o _e _k
    __crypto_kx_x25519_op "$mul" "$Z" _e _o
    eval "__CRYPTO_KX_X25519_STEP$k=\$__crypto_kx_x25519_e"
    k=$((k + 1))
  done

  # _o = 1/_q = _q^(p-2): the default's addition chain.
  data.array.clear __CRYPTO_KX_X25519_INV
  data.array.clear __CRYPTO_KX_X25519_INVN
  while read -r k t X Z U; do
    __crypto_kx_x25519_e=
    case $t in mul) t=$mul ;; sq) t=$sq ;; esac
    __crypto_kx_x25519_op "$t" "$X" "$Z" "$U"
    data.array.append __CRYPTO_KX_X25519_INV "$__crypto_kx_x25519_e"
    data.array.append __CRYPTO_KX_X25519_INVN "$k"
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

  for t in a b c d e k l m n o p q r s u tt gg; do
    i=0
    while [ "$i" -lt "$n" ]; do
      __CRYPTO_KX_X25519_VARS="$__CRYPTO_KX_X25519_VARS _$t$i"
      i=$((i + 1))
    done
  done

  # Made once: the 32 input bytes out of the positional parameters; the 17-bit limbs of the point
  # (limb i is bits 17i to 17i+16 of the little-endian number, within three bytes; bit 255 is
  # ignored); the ladder's starting points; and the final reduction below p.
  i=0
  while [ "$i" -lt 32 ]; do
    j=$((i + 1))
    __CRYPTO_KX_X25519_BYTEVARS="$__CRYPTO_KX_X25519_BYTEVARS _x_s$i _x_b$i"
    __CRYPTO_KX_X25519_ASSIGN_S="${__CRYPTO_KX_X25519_ASSIGN_S}_x_s$i=\${$j};"
    __CRYPTO_KX_X25519_ASSIGN_B="${__CRYPTO_KX_X25519_ASSIGN_B}_x_b$i=\${$j};"
    i=$((i + 1))
  done
  __CRYPTO_KX_X25519_INITP='_p0=1;_q0=0;_r0=$_u0;_s0=1;'
  __CRYPTO_KX_X25519_UNPACK=
  i=0
  while [ "$i" -lt "$n" ]; do
    j=$((17 * i / 8))
    __CRYPTO_KX_X25519_UNPACK="${__CRYPTO_KX_X25519_UNPACK}_u$i=\$(((_x_b$j | _x_b$((j + 1)) << 8 | _x_b$((j + 2)) << 16) >> $((17 * i % 8)) & $m17));"
    [ "$i" -eq 0 ] || __CRYPTO_KX_X25519_INITP="${__CRYPTO_KX_X25519_INITP}_p$i=0;_q$i=0;_r$i=\$_u$i;_s$i=0;"
    i=$((i + 1))
  done
  # _o: carried twice (all limbs below 2^17, the value below 2^255 + 2^17), then p subtracted once
  # when _o >= p: _x_t, the carry out of bit 255 of _o + 19, is 1 exactly then, and adding 19 and
  # dropping bit 255 subtracts p.
  c=$carry$carry
  c=${c//_tt/_o}
  c="${c}_x_t=19;"
  i=0
  while [ "$i" -lt "$n" ]; do
    c="${c}_x_t=\$(((_o$i + _x_t) >> 17));"
    i=$((i + 1))
  done
  c="${c}_o0=\$((_o0 + 19 * _x_t));"
  i=0
  while [ "$i" -lt 14 ]; do
    c="${c}_o$((i + 1))=\$((_o$((i + 1)) + (_o$i >> 17)));_o$i=\$((_o$i & $m17));"
    i=$((i + 1))
  done
  __CRYPTO_KX_X25519_REDUCE="${c}_o14=\$((_o14 & $m17));"
}

__crypto_kx_x25519() { # SCALAR U OUT
  data.array.isarray "$3" || return 2
  [ $# -eq 3 ] || return 2
  [ -n "$__CRYPTO_KX_X25519_STEP0" ] || __crypto_kx_x25519_init
  local _x_out=$3 _x_k_b _x_u_b
  data.bytes.valid "$1" _x_k_b || return 2
  data.bytes.valid "$2" _x_u_b || return 2
  shlibs.isvarname "$_x_out" || return 2
  set -- $_x_k_b
  [ $# -eq 32 ] || return 2
  set -- $_x_u_b
  [ $# -eq 32 ] || return 2

  eval "local $__CRYPTO_KX_X25519_VARS $__CRYPTO_KX_X25519_BYTEVARS"
  local _x_t _x_i _x_e _x_n _x_acc=0 _x_bits=0 _x_r=
  set -- $_x_k_b
  eval "$__CRYPTO_KX_X25519_ASSIGN_S"
  set -- $_x_u_b
  eval "$__CRYPTO_KX_X25519_ASSIGN_B"
  eval "$__CRYPTO_KX_X25519_UNPACK"
  _x_s0=$((_x_s0 & 248))
  _x_s31=$(((_x_s31 & 127) | 64))
  eval "$__CRYPTO_KX_X25519_INITP"

  # the ladder: the step with the points exchanged for a 1 bit (see the default)
  _x_t=254
  while [ "$_x_t" -ge 0 ]; do
    eval "_x_e=\$_x_s$((_x_t >> 3))"
    if [ $(( (_x_e >> (_x_t & 7)) & 1 )) -eq 1 ]; then
      eval "$__CRYPTO_KX_X25519_STEP1"
    else
      eval "$__CRYPTO_KX_X25519_STEP0"
    fi
    _x_t=$((_x_t - 1))
  done

  # _o = x2 / z2, each entry of the chain run COUNT times
  data.array.length __CRYPTO_KX_X25519_INV _x_n
  _x_i=0
  while [ "$_x_i" -lt "$_x_n" ]; do
    data.array.get __CRYPTO_KX_X25519_INV "$_x_i" _x_e
    data.array.get __CRYPTO_KX_X25519_INVN "$_x_i" _x_t
    while [ "$_x_t" -gt 0 ]; do
      eval "$_x_e"
      _x_t=$((_x_t - 1))
    done
    _x_i=$((_x_i + 1))
  done
  eval "$__CRYPTO_KX_X25519_REDUCE"

  # limbs -> 32 little-endian bytes (31 whole bytes and the top 7 bits)
  _x_i=0
  while [ "$_x_i" -lt 15 ]; do
    eval "_x_acc=\$((_x_acc | _o$_x_i << _x_bits))"
    _x_bits=$((_x_bits + 17))
    while [ "$_x_bits" -ge 8 ]; do
      _x_r="$_x_r $((_x_acc & 255))"
      _x_acc=$((_x_acc >> 8)) _x_bits=$((_x_bits - 8))
    done
    _x_i=$((_x_i + 1))
  done
  data.array.fill "$_x_out" $_x_r $_x_acc
}
