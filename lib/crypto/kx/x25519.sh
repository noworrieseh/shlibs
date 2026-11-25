shlibs.import data.array.local data.array.global
shlibs.import data.array.isarray

# POSIX sh (dash) variant of kx/x25519.  See kx/x25519 for the contract.  The field arithmetic is
# the same as the portable default: ten 25.5-bit limbs in scalars, generated add/sub/carry/mul/sq
# templates, two ladder steps (instead of a conditional swap) and the standard inversion chain.
# dash has no comma operator and does not evaluate a variable holding arithmetic as an expression,
# so a template here is a list of plain assignments ("v=$((...));") and a field operation is one
# eval of that text.  Byte arrays are data.array.* proxies throughout, as data.bytes writes them.

shlibs.import crypto.util data.bytes.valid data.bytes.fromwords data.array.clear data.array.push data.array.length data.array.get

__CRYPTO_KX_X25519_STEP0=   # ladder step for a scalar bit of 0
__CRYPTO_KX_X25519_STEP1=   # the same step with the two points exchanged, for a bit of 1
__CRYPTO_KX_X25519_VARS=    # limb and temporary variables, made local in every call
__CRYPTO_KX_X25519_BYTEVARS=
__CRYPTO_KX_X25519_ASSIGN_S=
__CRYPTO_KX_X25519_ASSIGN_B=
__CRYPTO_KX_X25519_INITP=

# __crypto_kx_x25519_op TEMPLATE H [F [G]]   append TEMPLATE, specialised, to __crypto_kx_x25519_e.
# The templates use @H@, @F@ and @G@ markers rather than bare letters, so a left-to-right scan is
# enough (a multiplication writes its operands in the opposite order to an addition).
__crypto_kx_x25519_op() {
  local _s=$1 _h=$2 _f=${3:-} _g=${4:-} _out= _pre _rest
  while :; do
    case $_s in
      *@*)
        _pre=${_s%%@*}
        _rest=${_s#*@}
        _out=$_out$_pre
        case $_rest in
          H@*) _out=$_out$_h; _rest=${_rest#H@} ;;
          F@*) _out=$_out$_f; _rest=${_rest#F@} ;;
          G@*) _out=$_out$_g; _rest=${_rest#G@} ;;
          *)   _out=$_out@;   _rest=${_rest#?} ;;
        esac
        _s=$_rest
        ;;
      *) _out=$_out$_s; break ;;
    esac
  done
  __crypto_kx_x25519_e=$__crypto_kx_x25519_e$_out
}

__crypto_kx_x25519_init() {
  data.array.isarray __CRYPTO_KX_X25519_INV || data.array.global __CRYPTO_KX_X25519_INV   # module state
  data.array.isarray __CRYPTO_KX_X25519_INVN || data.array.global __CRYPTO_KX_X25519_INVN   # module state
  local i j k t X Z U V m26=$(( (1 << 26) - 1 )) m25=$(( (1 << 25) - 1 ))
  local add= sub= cpy= carry= store= mul= sq= m24=

  # Carry the accumulators _tt0.._tt9 once (the carry out of limb 9 wraps to limb 0 times 19),
  # then store them in the result.
  i=0
  while [ "$i" -lt 9 ]; do
    j=$((i + 1))
    if [ $((i & 1)) -eq 1 ]; then
      carry="${carry}_tt$j=\$((_tt$j + (_tt$i >> 25)));_tt$i=\$((_tt$i & $m25));"
    else
      carry="${carry}_tt$j=\$((_tt$j + (_tt$i >> 26)));_tt$i=\$((_tt$i & $m26));"
    fi
    i=$((i + 1))
  done
  carry="${carry}_tt0=\$((_tt0 + 19 * (_tt9 >> 25)));_tt9=\$((_tt9 & $m25));_tt1=\$((_tt1 + (_tt0 >> 26)));_tt0=\$((_tt0 & $m26));"

  i=0
  while [ "$i" -lt 10 ]; do
    add="${add}@H@$i=\$((@F@$i + @G@$i));"
    sub="${sub}@H@$i=\$((@F@$i - @G@$i));"
    cpy="${cpy}@H@$i=\$((@F@$i));"
    store="${store}@H@$i=\$((_tt$i));"
    m24="${m24}_tt$i=\$((@G@$i + 121665 * @F@$i));"
    i=$((i + 1))
  done
  m24=$m24$carry$store

  # H = F*G.  Product F[i]*G[j] goes to limb (i+j) mod 10, doubled when i and j are both odd,
  # times 19 when i+j >= 10.  _ff = 2*F, _gg = 19*G.
  i=1
  while [ "$i" -lt 10 ]; do
    mul="${mul}_gg$i=\$((19 * @G@$i));"
    if [ $((i & 1)) -eq 1 ]; then mul="${mul}_ff$i=\$((2 * @F@$i));"; fi
    i=$((i + 1))
  done
  k=0
  while [ "$k" -lt 10 ]; do
    t=
    i=0
    while [ "$i" -lt 10 ]; do
      j=$(( (k - i + 10) % 10 ))
      if [ $((i & 1)) -eq 1 ] && [ $((j & 1)) -eq 1 ]; then t="${t}+_ff$i*"; else t="${t}+@F@$i*"; fi
      if [ $((i + j)) -ge 10 ]; then t="${t}_gg$j"; else t="${t}@G@$j"; fi
      i=$((i + 1))
    done
    mul="${mul}_tt$k=\$((${t#+}));"
    k=$((k + 1))
  done
  mul=$mul$carry$store

  # H = F*F: each product of two different limbs taken once, doubled.  _ff = 2*F, _gg = 19*F,
  # _hh = 38*F.
  i=0
  while [ "$i" -lt 10 ]; do
    sq="${sq}_ff$i=\$((2 * @F@$i));"
    if [ "$i" -ge 5 ]; then sq="${sq}_gg$i=\$((19 * @F@$i));"; fi
    if [ "$i" -ge 5 ] && [ $((i & 1)) -eq 1 ]; then sq="${sq}_hh$i=\$((38 * @F@$i));"; fi
    i=$((i + 1))
  done
  k=0
  while [ "$k" -lt 10 ]; do
    t=
    i=0
    while [ "$i" -lt 10 ]; do
      j=$i
      while [ "$j" -lt 10 ]; do
        if [ $(( (i + j) % 10 )) -eq "$k" ]; then
          if [ "$i" -eq "$j" ]; then
            if [ "$i" -lt 5 ]; then
              if [ $((i & 1)) -eq 1 ]; then t="${t}+_ff$i*@F@$i"; else t="${t}+@F@$i*@F@$i"; fi
            elif [ $((i & 1)) -eq 1 ]; then t="${t}+@F@$i*_hh$i"
            else t="${t}+@F@$i*_gg$i"; fi
          elif [ $((i & 1)) -eq 1 ] && [ $((j & 1)) -eq 1 ]; then
            if [ $((i + j)) -ge 10 ]; then t="${t}+_ff$i*_hh$j"; else t="${t}+_ff$i*_ff$j"; fi
          elif [ $((i + j)) -ge 10 ]; then t="${t}+_ff$i*_gg$j"
          else t="${t}+_ff$i*@F@$j"; fi
        fi
        j=$((j + 1))
      done
      i=$((i + 1))
    done
    sq="${sq}_tt$k=\$((${t#+}));"
    k=$((k + 1))
  done
  sq=$sq$carry$store

  # The ladder step.  _u = x1 (the input point); _p,_q = x2,z2; _r,_s = x3,z3.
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

  # _o = 1/_q = _q^(p-2), p-2 = 2^255 - 21: the usual addition chain, 254 squarings and 11
  # multiplications.  Each line: COUNT TEMPLATE H F G.
  data.array.clear __CRYPTO_KX_X25519_INV
  data.array.clear __CRYPTO_KX_X25519_INVN
  while read -r k t X Z U; do
    __crypto_kx_x25519_e=
    case $t in mul) t=$mul ;; sq) t=$sq ;; esac
    __crypto_kx_x25519_op "$t" "$X" "$Z" "$U"
    data.array.push __CRYPTO_KX_X25519_INV "$__crypto_kx_x25519_e"
    data.array.push __CRYPTO_KX_X25519_INVN "$k"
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

  for t in a b c d e k l m n o p q r s u tt ff gg hh; do
    i=0
    while [ "$i" -lt 10 ]; do
      __CRYPTO_KX_X25519_VARS="$__CRYPTO_KX_X25519_VARS _$t$i"
      i=$((i + 1))
    done
  done

  # Code, made once: copy the 32 input bytes out of the positional parameters, and set up the
  # ladder's projective points.
  i=0
  while [ "$i" -lt 32 ]; do
    j=$((i + 1))
    __CRYPTO_KX_X25519_BYTEVARS="$__CRYPTO_KX_X25519_BYTEVARS _x_s$i _x_b$i"
    __CRYPTO_KX_X25519_ASSIGN_S="${__CRYPTO_KX_X25519_ASSIGN_S}_x_s$i=\${$j};"
    __CRYPTO_KX_X25519_ASSIGN_B="${__CRYPTO_KX_X25519_ASSIGN_B}_x_b$i=\${$j};"
    i=$((i + 1))
  done
  __CRYPTO_KX_X25519_INITP='_p0=1;_q0=0;_r0=$_u0;_s0=1;'
  i=1
  while [ "$i" -lt 10 ]; do
    __CRYPTO_KX_X25519_INITP="${__CRYPTO_KX_X25519_INITP}_p$i=0;_q$i=0;_r$i=\$_u$i;_s$i=0;"
    i=$((i + 1))
  done
}

__crypto_kx_x25519() { # SCALAR U OUT
  data.array.isarray "$3" || return 2   # a data.array made by data.array.global or data.array.local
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
  local _x_t _x_i _x_e _x_byte _x_n
  set -- $_x_k_b
  eval "$__CRYPTO_KX_X25519_ASSIGN_S"
  set -- $_x_u_b
  eval "$__CRYPTO_KX_X25519_ASSIGN_B"

  # The point's u coordinate: little-endian bytes -> limbs (bit 255 is ignored; a value >= p needs
  # no reduction here).  Limb i starts at bit ceil(25.5*i); four bytes always cover it.
  eval '
_u0=$(((_x_b0 | _x_b1 << 8 | _x_b2 << 16 | _x_b3 << 24) & 67108863));
_u1=$(((_x_b3 | _x_b4 << 8 | _x_b5 << 16 | _x_b6 << 24) >> 2 & 33554431));
_u2=$(((_x_b6 | _x_b7 << 8 | _x_b8 << 16 | _x_b9 << 24) >> 3 & 67108863));
_u3=$(((_x_b9 | _x_b10 << 8 | _x_b11 << 16 | _x_b12 << 24) >> 5 & 33554431));
_u4=$(((_x_b12 | _x_b13 << 8 | _x_b14 << 16 | _x_b15 << 24) >> 6 & 67108863));
_u5=$(((_x_b16 | _x_b17 << 8 | _x_b18 << 16 | _x_b19 << 24) & 33554431));
_u6=$(((_x_b19 | _x_b20 << 8 | _x_b21 << 16 | _x_b22 << 24) >> 1 & 67108863));
_u7=$(((_x_b22 | _x_b23 << 8 | _x_b24 << 16 | _x_b25 << 24) >> 3 & 33554431));
_u8=$(((_x_b25 | _x_b26 << 8 | _x_b27 << 16 | _x_b28 << 24) >> 4 & 67108863));
_u9=$(((_x_b28 | _x_b29 << 8 | _x_b30 << 16 | _x_b31 << 24) >> 6 & 33554431));
_x_s0=$((_x_s0 & 248));
_x_s31=$(((_x_s31 & 127) | 64));
'

  # (x2:z2) = (1:0), (x3:z3) = (x1:1)
  eval "$__CRYPTO_KX_X25519_INITP"

  # The reference algorithm swaps the points when the scalar bit differs from the previous one,
  # which leaves them exchanged exactly while the current bit is 1.  Nothing is swapped here: the
  # step with the points exchanged runs for a 1 bit.
  _x_t=254
  while [ "$_x_t" -ge 0 ]; do
    eval "_x_byte=\$_x_s$((_x_t >> 3))"
    if [ $(( (_x_byte >> (_x_t & 7)) & 1 )) -eq 1 ]; then
      eval "$__CRYPTO_KX_X25519_STEP1"
    else
      eval "$__CRYPTO_KX_X25519_STEP0"
    fi
    _x_t=$((_x_t - 1))
  done

  # _o = x2 / z2.  Each entry of the chain is an expression; run it COUNT times.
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

  # Reduce _o to [0,p): _x_t becomes 1 when _o >= p, then p*_x_t is subtracted by adding 19*_x_t
  # and dropping bit 255.
  eval '
_x_t=$(((19 * _o9 + 16777216) >> 25));
_x_t=$(((_o0 + _x_t) >> 26));
_x_t=$(((_o1 + _x_t) >> 25));
_x_t=$(((_o2 + _x_t) >> 26));
_x_t=$(((_o3 + _x_t) >> 25));
_x_t=$(((_o4 + _x_t) >> 26));
_x_t=$(((_o5 + _x_t) >> 25));
_x_t=$(((_o6 + _x_t) >> 26));
_x_t=$(((_o7 + _x_t) >> 25));
_x_t=$(((_o8 + _x_t) >> 26));
_x_t=$(((_o9 + _x_t) >> 25));
_o0=$((_o0 + 19 * _x_t));
_o1=$((_o1 + (_o0 >> 26))); _o0=$((_o0 & 67108863));
_o2=$((_o2 + (_o1 >> 25))); _o1=$((_o1 & 33554431));
_o3=$((_o3 + (_o2 >> 26))); _o2=$((_o2 & 67108863));
_o4=$((_o4 + (_o3 >> 25))); _o3=$((_o3 & 33554431));
_o5=$((_o5 + (_o4 >> 26))); _o4=$((_o4 & 67108863));
_o6=$((_o6 + (_o5 >> 25))); _o5=$((_o5 & 33554431));
_o7=$((_o7 + (_o6 >> 26))); _o6=$((_o6 & 67108863));
_o8=$((_o8 + (_o7 >> 25))); _o7=$((_o7 & 33554431));
_o9=$((_o9 + (_o8 >> 26))); _o8=$((_o8 & 67108863));
_o9=$((_o9 & 33554431));
'

  # limbs -> four 64-bit words (bits shifted out at the top are meant to go) -> 32 bytes
  data.bytes.fromwords 8 "$_x_out" le \
    "$((_o0 | _o1 << 26 | _o2 << 51))" "$((_o2 >> 13 | _o3 << 13 | _o4 << 38))" \
    "$((_o5 | _o6 << 25 | _o7 << 51))" "$((_o7 >> 13 | _o8 << 12 | _o9 << 38))"
}
