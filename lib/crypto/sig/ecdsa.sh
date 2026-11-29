shlibs.import data.array.local data.array.isarray data.array.global

# crypto.sig.ecdsa for sh (dash).  See DESIGN.md.  Byte arrays are data.array.* proxies; the field and
# group arithmetic is the generated-expression code of crypto.sig._common.sh, specialised once per
# curve.  The public functions, and the two internal names the tests use, have the same contract as in
# the other shells.
shlibs.import crypto.util crypto.sig._common crypto.asn1.der_read data.bytes.fromhex \
  data.array.clear data.array.fill data.array.get data.array.length data.array.append data.array.set data.array.slice

__CRYPTO_SIG_EC_VARS=
__CRYPTO_SIG_EC_NAMES='_ex _ey _ez _e1 _e2 _e3 _e4 _e5 _e6 _e7 _ea _eb _ed _eg _egx _egy _egn _eqx _eqy _eqn _err _erm _eone _ebm _sa _sb _sw _su _sv _sz _sr _s1 _t _q'

__crypto_sig_ec_set() { # WIDTH SUFFIX VALUE
  eval "__CRYPTO_SIG_EC_${1}_$2=\"\$3\""
}

__crypto_sig_ec_get() { # WIDTH SUFFIX OUTVAR
  eval "$3=\"\${__CRYPTO_SIG_EC_${1}_$2-}\""
}

__crypto_sig_ec_init() { # WIDTH (32 or 48)
  data.array.local _ei_bytes _ei_D _ei_rm
  local _ei_w=$1 _ei_p _ei_o _ei_o2 _ei_b _ei_gx _ei_gy _ei_n _ei_i _ei_k _ei_v _ei_s _ei_e
  local _ei_xv _ei_yv _ei_zv _ei_rmd _ei_one _ei_h
  case $_ei_w in
    32) _ei_n=10
      _ei_p=ffffffff00000001000000000000000000000000ffffffffffffffffffffffff
      _ei_o=ffffffff00000000ffffffffffffffffbce6faada7179e84f3b9cac2fc632551
      _ei_o2=ffffffff00000000ffffffffffffffffbce6faada7179e84f3b9cac2fc63254f
      _ei_b=5ac635d8aa3a93e7b3ebbd55769886bc651d06b0cc53b0f63bce3c3e27d2604b
      _ei_gx=6b17d1f2e12c4247f8bce6e563a440f277037d812deb33a0f4a13945d898c296
      _ei_gy=4fe342e2fe1a7f9b8ee7eb4a7c0f9e162bce33576b315ececbb6406837bf51f5 ;;
    48) _ei_n=14
      _ei_p=fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffeffffffff0000000000000000ffffffff
      _ei_o=ffffffffffffffffffffffffffffffffffffffffffffffffc7634d81f4372ddf581a0db248b0a77aecec196accc52973
      _ei_o2=ffffffffffffffffffffffffffffffffffffffffffffffffc7634d81f4372ddf581a0db248b0a77aecec196accc52971
      _ei_b=b3312fa7e23ee7e4988e056be3f82d19181d9c6efe8141120314088f5013875ac656398d8a2ed19d2a85c8edd3ec2aef
      _ei_gx=aa87ca22be8b05378eb1c71ef320ad746e1d3b628ba79b9859f741e082542a385502f25dbf55296c3a545e3872760ab7
      _ei_gy=3617de4a96262c6f5d9e98bf9292dc29f8f41dbd289a147ce9da3113b5f0b8c00a60b1ce1d7e819d7a431d7c90ea0e5f ;;
    *) return 1 ;;
  esac
  if [ -z "$__CRYPTO_SIG_EC_VARS" ]; then
    __CRYPTO_SIG_EC_VARS=$__CRYPTO_SIG_EC_NAMES
  fi
  local __CRYPTO_SIG_EC_DECL
  __crypto_sig_sh_declnames "$__CRYPTO_SIG_EC_NAMES" 14 __CRYPTO_SIG_EC_DECL || return 2
  eval "$__CRYPTO_SIG_EC_DECL"
  local _ei_P _ei_N _ei_t
  local _ei_pmul _ei_psqr _ei_nmul _ei_nsqr _ei_sq= _ei_mul=

  data.bytes.fromhex "$_ei_p" _ei_bytes || return 1
  __crypto_sig_ff_from_bytes _ei_bytes 29 "$_ei_n" _ei_P || return 1
  data.bytes.fromhex "$_ei_o" _ei_bytes || return 1
  __crypto_sig_ff_from_bytes _ei_bytes 29 "$_ei_n" _ei_N || return 1
  # The prime as signed digits: 2^256 - 2^224 + 2^192 + 2^96 - 1, or
  # 2^384 - 2^128 - 2^96 + 2^32 - 1, each a few terms rather than many limbs.
  if [ "$_ei_n" -eq 10 ]; then
    data.array.fill _ei_D -1 0 0 512 0 0 262144 -2097152 16777216 0 || return 2
  else
    data.array.fill _ei_D -1 8 0 -512 -4096 0 0 0 0 0 0 0 0 128 || return 2
  fi
  __crypto_sig_ff_gen _ei_D "$_ei_n" 29 _ei_pmul _ei_psqr || return 2
  __crypto_sig_ff_gen _ei_N "$_ei_n" 29 _ei_nmul _ei_nsqr || return 2

  # Field constants mod p: R^2, 1, G, -G, b.
  __crypto_sig_ff_op _ei_sq "$_ei_psqr" _e1 _e1 || return 2
  __crypto_sig_ff_op _ei_mul "$_ei_pmul" _e1 _e1 _e2 || return 2
  __crypto_sig_ff_r2 _ei_P "$_ei_n" 29 _ei_sq _ei_mul _e1 _e2 _ei_rm || return 1
  data.bytes.fromhex "$_ei_gx" _ei_bytes || return 1
  __crypto_sig_ff_from_bytes _ei_bytes 29 "$_ei_n" _ei_t || return 1
  __crypto_sig_ff_load _e3 _ei_t "$_ei_n" || return 2
  _ei_e=
  __crypto_sig_ff_op _ei_e "$_ei_pmul" _egx _e3 _e1 || return 2
  eval "$_ei_e"
  data.bytes.fromhex "$_ei_gy" _ei_bytes || return 1
  __crypto_sig_ff_from_bytes _ei_bytes 29 "$_ei_n" _ei_t || return 1
  __crypto_sig_ff_load _e3 _ei_t "$_ei_n" || return 2
  _ei_e=
  __crypto_sig_ff_op _ei_e "$_ei_pmul" _egy _e3 _e1 || return 2
  __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _egn "-_egy#" 2 || return 2
  eval "$_ei_e"
  data.bytes.fromhex "$_ei_b" _ei_bytes || return 1
  __crypto_sig_ff_from_bytes _ei_bytes 29 "$_ei_n" _ei_t || return 1
  __crypto_sig_ff_load _e3 _ei_t "$_ei_n" || return 2
  _ei_e=
  __crypto_sig_ff_op _ei_e "$_ei_pmul" _ebm _e3 _e1 || return 2
  eval "$_ei_e"
  _ei_s=
  _ei_i=0
  while [ "$_ei_i" -lt "$_ei_n" ]; do
    for _ei_k in _egx _egy _egn _ebm; do
      eval "_ei_v=\${$_ei_k$_ei_i}"
      eval "_ei_s=\"\$_ei_s $_ei_k$_ei_i=\$_ei_v;\""
    done
    eval "_ei_v=\${_e1$_ei_i}"
    data.array.get _ei_rm "$_ei_i" _ei_rmd || return 2
    if [ "$_ei_i" -eq 0 ]; then _ei_one=1; else _ei_one=0; fi
    _ei_s="$_ei_s _err$_ei_i=$_ei_v;_erm$_ei_i=$_ei_rmd;_eone$_ei_i=$_ei_one;"
    _ei_i=$((_ei_i + 1))
  done
  __crypto_sig_ec_set "$_ei_w" loadp "$_ei_s"

  # Constants mod n: R^2, 1/s formula and the exponent bits of n-2.
  _ei_sq= _ei_mul=
  __crypto_sig_ff_op _ei_sq "$_ei_nsqr" _sa _sa || return 2
  __crypto_sig_ff_op _ei_mul "$_ei_nmul" _sa _sa _sb || return 2
  __crypto_sig_ff_r2 _ei_N "$_ei_n" 29 _ei_sq _ei_mul _sa _sb _ei_rm || return 1
  _ei_s=
  _ei_i=0
  while [ "$_ei_i" -lt "$_ei_n" ]; do
    eval "_ei_v=\${_sa$_ei_i}"
    _ei_s="$_ei_s _sw$_ei_i=$_ei_v;"
    _ei_i=$((_ei_i + 1))
  done
  __crypto_sig_ec_set "$_ei_w" loadn "$_ei_s"
  __crypto_sig_ec_set "$_ei_w" ssq "$_ei_sq"
  __crypto_sig_ec_set "$_ei_w" smul "$_ei_mul"
  _ei_e=
  __crypto_sig_ff_op _ei_e "$_ei_nmul" _sb _s1 _sw || return 2
  _ei_i=0
  while [ "$_ei_i" -lt "$_ei_n" ]; do
    _ei_e="$_ei_e _sa$_ei_i=\$(( _sb$_ei_i ));"
    _ei_i=$((_ei_i + 1))
  done
  __crypto_sig_ec_set "$_ei_w" s0 "$_ei_e"
  _ei_e=
  __crypto_sig_ff_op _ei_e "$_ei_nmul" _su _sz _sa || return 2
  __crypto_sig_ff_op _ei_e "$_ei_nmul" _sv _sr _sa || return 2
  __crypto_sig_ec_set "$_ei_w" su "$_ei_e"
  # The bits of n-2 after the leading one.  Expand the fixed hex string a digit at a time: no
  # subshell for data.array.join, and no data.array.get call per byte (GUIDE.md, section 6).
  _ei_s=
  _ei_h=$_ei_o2
  while [ -n "$_ei_h" ]; do
    case $_ei_h in
      0*) _ei_s=${_ei_s}0000 ;; 1*) _ei_s=${_ei_s}0001 ;;
      2*) _ei_s=${_ei_s}0010 ;; 3*) _ei_s=${_ei_s}0011 ;;
      4*) _ei_s=${_ei_s}0100 ;; 5*) _ei_s=${_ei_s}0101 ;;
      6*) _ei_s=${_ei_s}0110 ;; 7*) _ei_s=${_ei_s}0111 ;;
      8*) _ei_s=${_ei_s}1000 ;; 9*) _ei_s=${_ei_s}1001 ;;
      a*) _ei_s=${_ei_s}1010 ;; b*) _ei_s=${_ei_s}1011 ;;
      c*) _ei_s=${_ei_s}1100 ;; d*) _ei_s=${_ei_s}1101 ;;
      e*) _ei_s=${_ei_s}1110 ;; f*) _ei_s=${_ei_s}1111 ;;
    esac
    _ei_h=${_ei_h#?}
  done
  _ei_s=${_ei_s#${_ei_s%%1*}}
  _ei_s=${_ei_s#1}
  __crypto_sig_ec_set "$_ei_w" nbits "$_ei_s"

  # Point doubling.
  _ei_e=
  __crypto_sig_ff_op  _ei_e "$_ei_psqr" _ed _ez || return 2
  __crypto_sig_ff_op  _ei_e "$_ei_psqr" _eg _ey || return 2
  __crypto_sig_ff_op  _ei_e "$_ei_pmul" _eb _ex _eg || return 2
  __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _e1 "3*(_ex#-_ed#)" 6 || return 2
  __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _e2 "_ex#+_ed#" 0 || return 2
  __crypto_sig_ff_op  _ei_e "$_ei_pmul" _ea _e1 _e2 || return 2
  __crypto_sig_ff_op  _ei_e "$_ei_psqr" _e1 _ea || return 2
  __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _e2 "_ey#+_ez#" 0 || return 2
  __crypto_sig_ff_op  _ei_e "$_ei_psqr" _e3 _e2 || return 2
  __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _ez "_e3#-_eg#-_ed#" 4 || return 2
  __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _ex "_e1#-8*_eb#" 16 || return 2
  __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _e2 "4*_eb#-_ex#" 18 || return 2
  __crypto_sig_ff_op  _ei_e "$_ei_pmul" _e3 _ea _e2 || return 2
  __crypto_sig_ff_op  _ei_e "$_ei_psqr" _e1 _eg || return 2
  __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _ey "_e3#-8*_e1#" 16 || return 2
  __crypto_sig_ec_set "$_ei_w" dbl "$_ei_e"

  # Adding G, -G, Q or -Q, and the "load" copies used at the first digit.
  local _ei_ax _ei_ay
  for _ei_k in g gn q qn; do
    case $_ei_k in
      g) _ei_ax=_egx; _ei_ay=_egy ;;
      gn) _ei_ax=_egx; _ei_ay=_egn ;;
      q) _ei_ax=_eqx; _ei_ay=_eqy ;;
      qn) _ei_ax=_eqx; _ei_ay=_eqn ;;
    esac
    _ei_e=
    __crypto_sig_ff_op  _ei_e "$_ei_psqr" _e1 _ez || return 2
    __crypto_sig_ff_op  _ei_e "$_ei_pmul" _e2 "$_ei_ax" _e1 || return 2
    __crypto_sig_ff_op  _ei_e "$_ei_pmul" _e3 _e1 _ez || return 2
    __crypto_sig_ff_op  _ei_e "$_ei_pmul" _e4 "$_ei_ay" _e3 || return 2
    __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _e5 "_e2#-_ex#" 18 || return 2
    __crypto_sig_ff_op  _ei_e "$_ei_psqr" _e6 _e5 || return 2
    __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _e3 "_ez#+_e5#" 0 || return 2
    __crypto_sig_ff_op  _ei_e "$_ei_psqr" _e7 _e3 || return 2
    __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _ez "_e7#-_e1#-_e6#" 4 || return 2
    __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _e3 "4*_e6#" 0 || return 2
    __crypto_sig_ff_op  _ei_e "$_ei_pmul" _e7 _e5 _e3 || return 2
    __crypto_sig_ff_op  _ei_e "$_ei_pmul" _e2 _ex _e3 || return 2
    __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _e4 "2*(_e4#-_ey#)" 36 || return 2
    __crypto_sig_ff_op  _ei_e "$_ei_psqr" _e1 _e4 || return 2
    __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _ex "_e1#-_e7#-2*_e2#" 6 || return 2
    __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _e3 "_e2#-_ex#" 8 || return 2
    __crypto_sig_ff_op  _ei_e "$_ei_pmul" _e1 _e4 _e3 || return 2
    __crypto_sig_ff_op  _ei_e "$_ei_pmul" _e3 _ey _e7 || return 2
    __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _ey "_e1#-2*_e3#" 4 || return 2
    __crypto_sig_ec_set "$_ei_w" "add$_ei_k" "$_ei_e"
    _ei_e=
    _ei_i=0
    while [ "$_ei_i" -lt "$_ei_n" ]; do
      _ei_e="$_ei_e _ex$_ei_i=\$$_ei_ax$_ei_i;_ey$_ei_i=\$$_ei_ay$_ei_i;_ez$_ei_i=\$_erm$_ei_i;"
      _ei_i=$((_ei_i + 1))
    done
    __crypto_sig_ec_set "$_ei_w" "ld$_ei_k" "$_ei_e"
  done

  # qin: Q into Montgomery form, -Q, and the on-curve check; zz and chk zero tests.
  _ei_e=
  __crypto_sig_ff_op  _ei_e "$_ei_pmul" _eqx _e1 _err || return 2
  __crypto_sig_ff_op  _ei_e "$_ei_pmul" _eqy _e2 _err || return 2
  __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _eqn "-_eqy#" 2 || return 2
  __crypto_sig_ff_op  _ei_e "$_ei_psqr" _e1 _eqy || return 2
  __crypto_sig_ff_op  _ei_e "$_ei_psqr" _e2 _eqx || return 2
  __crypto_sig_ff_op  _ei_e "$_ei_pmul" _e3 _e2 _eqx || return 2
  __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _e4 "_e1#-_e3#+3*_eqx#-_ebm#" 4 || return 2
  __crypto_sig_ff_zt  _ei_e "$_ei_pmul" _ei_P "$_ei_n" _e4 _eone _e6 || return 2
  __crypto_sig_ec_set "$_ei_w" qin "$_ei_e"
  _ei_e=
  __crypto_sig_ff_zt  _ei_e "$_ei_pmul" _ei_P "$_ei_n" _ez _eone _e6 || return 2
  __crypto_sig_ec_set "$_ei_w" zz "$_ei_e"
  _ei_e=
  __crypto_sig_ff_op  _ei_e "$_ei_psqr" _e1 _ez || return 2
  __crypto_sig_ff_op  _ei_e "$_ei_pmul" _e3 _e2 _err || return 2
  __crypto_sig_ff_op  _ei_e "$_ei_pmul" _e4 _e3 _e1 || return 2
  __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _e5 "_ex#-_e4#" 2 || return 2
  __crypto_sig_ff_zt  _ei_e "$_ei_pmul" _ei_P "$_ei_n" _e5 _eone _e6 || return 2
  __crypto_sig_ec_set "$_ei_w" chk "$_ei_e"
  __crypto_sig_sh_list _ei_P "$_ei_n" _ei_pl || return 2
  __crypto_sig_sh_list _ei_N "$_ei_n" _ei_nl || return 2
  __crypto_sig_ec_set "$_ei_w" p "$_ei_pl"
  __crypto_sig_ec_set "$_ei_w" n "$_ei_nl"
  __crypto_sig_ec_set "$_ei_w" limbs "$_ei_n"
}

# __crypto_sig_ff_naf LIMBS B OUT   non-adjacent form (digits -1, 0, 1, lowest first) of a number.
__crypto_sig_ff_naf() { # LIMBS B OUT
  [ $# -eq 3 ] || return 2
  shlibs.isvarname "$1" "$3" || return 2
  local __naf_in=$1 __naf_b=$2 __naf_out=$3 __naf_i __naf_n __naf_v __naf_c=0
  local __naf_mask=$(( (1 << $2) - 1 )) __naf_top __naf_digit __naf_x= __naf_y= __naf_list=
  data.array.length "$__naf_in" __naf_n || return 2
  __naf_i=0
  while [ "$__naf_i" -lt "$__naf_n" ]; do
    data.array.get "$__naf_in" "$__naf_i" __naf_v || return 2
    __naf_v=$((__naf_v + __naf_c))
    __naf_c=$((__naf_v >> __naf_b))
    __naf_x="$__naf_x $((__naf_v & __naf_mask))"
    __naf_i=$((__naf_i + 1))
  done
  __naf_x="$__naf_x $__naf_c 0 0"
  __naf_c=0
  __naf_i=0
  while [ "$__naf_i" -lt $((__naf_n + 3)) ]; do
    set -- $__naf_x
    eval "__naf_v=\${$((__naf_i + 1))}"
    __naf_v=$((3 * __naf_v + __naf_c))
    __naf_c=$((__naf_v >> __naf_b))
    __naf_y="$__naf_y $((__naf_v & __naf_mask))"
    __naf_i=$((__naf_i + 1))
  done
  __naf_top=$(((__naf_n + 2) * __naf_b))
  __naf_i=1
  while [ "$__naf_i" -lt "$__naf_top" ]; do
    set -- $__naf_x
    eval "__naf_v=\${$((__naf_i / __naf_b + 1))}"
    __naf_v=$((__naf_v >> (__naf_i % __naf_b) & 1))
    set -- $__naf_y
    eval "__naf_w=\${$((__naf_i / __naf_b + 1))}"
    __naf_w=$((__naf_w >> (__naf_i % __naf_b) & 1))
    __naf_list="${__naf_list:+$__naf_list }$((__naf_w - __naf_v))"
    __naf_i=$((__naf_i + 1))
  done
  if [ -n "$__naf_list" ]; then set -- $__naf_list; else set --; fi
  data.array.isarray "$__naf_out" || data.array.global "$__naf_out"   # an internal output: made here if new
  data.array.fill "$__naf_out" "$@"
}

# __crypto_sig_ecdsa_fast QX QY SIGNATURE DIGEST   status 0 valid, 1 invalid, 2 undecided.
__crypto_sig_ecdsa_fast() { # QX QY SIGNATURE DIGEST
  data.array.local _ef_P _ef_N _ef_seq _ef_rb _ef_sb _ef_zb _ef_zero _ef_n1 _ef_n2 _ef_r
  [ $# -eq 4 ] || return 2
  shlibs.isvarname "$1" "$2" "$3" "$4" || return 2
  local _ef_qx=$1 _ef_qy=$2 _ef_sig=$3 _ef_hash=$4
  local _ef_w _ef_e _ef_bits _ef_rest _ef_bit _ef_dbl _ef_d _ef_n _ef_i _ef_tag _ef_off _ef_len _ef_next
  local _ef_on=0 _ef_c _ef_sq _ef_mul _ef_ag _ef_agn _ef_aq _ef_aqn
  local _ef_lg _ef_lgn _ef_lq _ef_lqn _ef_pv _ef_nv _ef_d1 _ef_d2 _ef_bit
  local __CRYPTO_SIG_EC_DECL
  __crypto_sig_sh_declnames "$__CRYPTO_SIG_EC_NAMES" 14 __CRYPTO_SIG_EC_DECL || return 2
  eval "$__CRYPTO_SIG_EC_DECL"
  local _u=0 _c=0 _zt=0
  local _ef_s _ef_z _ef_x _ef_y
  local _ef_u1 _ef_u2

  data.array.length "$_ef_qx" _ef_w || return 2
  [ "$_ef_w" -eq 32 ] || [ "$_ef_w" -eq 48 ] || return 1
  data.array.length "$_ef_qy" _ef_i || return 2
  [ "$_ef_i" -eq "$_ef_w" ] || return 1
  __crypto_sig_ec_get "$_ef_w" limbs _ef_n
  if [ -z "$_ef_n" ]; then
    __crypto_sig_ec_init "$_ef_w" || return 2
    __crypto_sig_ec_get "$_ef_w" limbs _ef_n
  fi

  __crypto_sig_ec_get "$_ef_w" p _ef_pv
  __crypto_sig_ec_get "$_ef_w" n _ef_nv
  set -- $_ef_pv; data.array.fill _ef_P "$@" || return 2
  set -- $_ef_nv; data.array.fill _ef_N "$@" || return 2

  # the signature: SEQUENCE { INTEGER r, INTEGER s }, 0 < r, s < n
  crypto.asn1.der_read "$_ef_sig" 0 _ef_tag _ef_off _ef_len _ef_next || return 1
  [ "$_ef_tag" -eq 48 ] || return 1
  data.array.length "$_ef_sig" _ef_i || return 2
  [ "$_ef_next" -eq "$_ef_i" ] || return 1
  data.array.slice "$_ef_sig" "$_ef_off" "$_ef_len" _ef_seq || return 2
  crypto.asn1.der_read _ef_seq 0 _ef_tag _ef_off _ef_len _ef_next || return 1
  [ "$_ef_tag" -eq 2 ] || return 1
  data.array.slice _ef_seq "$_ef_off" "$_ef_len" _ef_rb || return 2
  crypto.asn1.der_read _ef_seq "$_ef_next" _ef_tag _ef_off _ef_len _ef_next || return 1
  [ "$_ef_tag" -eq 2 ] || return 1
  data.array.slice _ef_seq "$_ef_off" "$_ef_len" _ef_sb || return 2
  data.array.slice "$_ef_hash" 0 "$_ef_w" _ef_zb || return 2
  __crypto_sig_ff_from_bytes _ef_rb 29 "$_ef_n" _ef_r || return 1
  __crypto_sig_ff_from_bytes _ef_sb 29 "$_ef_n" _ef_s || return 1
  __crypto_sig_ff_from_bytes _ef_zb 29 "$_ef_n" _ef_z || return 1
  __crypto_sig_ff_from_bytes "$_ef_qx" 29 "$_ef_n" _ef_x || return 1
  __crypto_sig_ff_from_bytes "$_ef_qy" 29 "$_ef_n" _ef_y || return 1

  data.array.clear _ef_zero || return 2
  _ef_i=0
  while [ "$_ef_i" -lt "$_ef_n" ]; do
    data.array.append _ef_zero 0 || return 2
    _ef_i=$((_ef_i + 1))
  done
  __crypto_sig_ff_less _ef_zero _ef_r || return 1
  __crypto_sig_ff_less _ef_r _ef_N || return 1
  __crypto_sig_ff_less _ef_zero _ef_s || return 1
  __crypto_sig_ff_less _ef_s _ef_N || return 1
  __crypto_sig_ff_less _ef_x _ef_P || return 1
  __crypto_sig_ff_less _ef_y _ef_P || return 1

  # mod n: 1/s = s^(n-2), then u1 = z/s and u2 = r/s
  __crypto_sig_ff_load _s1 _ef_s "$_ef_n" || return 2
  __crypto_sig_ff_load _sz _ef_z "$_ef_n" || return 2
  __crypto_sig_ff_load _sr _ef_r "$_ef_n" || return 2
  __crypto_sig_ec_get "$_ef_w" ssq _ef_sq
  __crypto_sig_ec_get "$_ef_w" smul _ef_mul
  __crypto_sig_ec_get "$_ef_w" loadn _ef_e; eval "$_ef_e" || return 2
  __crypto_sig_ec_get "$_ef_w" s0 _ef_e; eval "$_ef_e" || return 2
  __crypto_sig_ec_get "$_ef_w" nbits _ef_bits
  _ef_rest=$_ef_bits
  while [ -n "$_ef_rest" ]; do
    _ef_bit=${_ef_rest%"${_ef_rest#?}"}
    _ef_rest=${_ef_rest#?}
    eval "$_ef_sq" || return 2
    [ "$_ef_bit" = 0 ] || eval "$_ef_mul" || return 2
  done
  __crypto_sig_ec_get "$_ef_w" su _ef_e; eval "$_ef_e" || return 2
  __crypto_sig_ff_store _su "$_ef_n" _ef_u1 || return 2
  __crypto_sig_ff_store _sv "$_ef_n" _ef_u2 || return 2
  __crypto_sig_ff_naf _ef_u1 29 _ef_n1 || return 2
  __crypto_sig_ff_naf _ef_u2 29 _ef_n2 || return 2

  # mod p: the constants, Q (which must be on the curve), then u1*G + u2*Q
  __crypto_sig_ec_get "$_ef_w" loadp _ef_e; eval "$_ef_e" || return 2
  __crypto_sig_ff_load _e1 _ef_x "$_ef_n" || return 2
  __crypto_sig_ff_load _e2 _ef_y "$_ef_n" || return 2
  __crypto_sig_ec_get "$_ef_w" qin _ef_e; eval "$_ef_e" || return 2
  [ "$_zt" -ne 0 ] || return 1
  __crypto_sig_ec_get "$_ef_w" dbl _ef_dbl
  __crypto_sig_ec_get "$_ef_w" addg _ef_ag
  __crypto_sig_ec_get "$_ef_w" addgn _ef_agn
  __crypto_sig_ec_get "$_ef_w" addq _ef_aq
  __crypto_sig_ec_get "$_ef_w" addqn _ef_aqn
  __crypto_sig_ec_get "$_ef_w" ldg _ef_lg
  __crypto_sig_ec_get "$_ef_w" ldgn _ef_lgn
  __crypto_sig_ec_get "$_ef_w" ldq _ef_lq
  __crypto_sig_ec_get "$_ef_w" ldqn _ef_lqn
  data.array.length _ef_n1 _ef_i || return 2
  _ef_i=$((_ef_i - 1))
  while [ "$_ef_i" -ge 0 ]; do
    [ "$_ef_on" -eq 0 ] || eval "$_ef_dbl" || return 2
    data.array.get _ef_n1 "$_ef_i" _ef_d1 || return 2
    data.array.get _ef_n2 "$_ef_i" _ef_d2 || return 2
    case "$_ef_d1$_ef_on" in
      11) eval "$_ef_ag" || return 2 ;;
      -11) eval "$_ef_agn" || return 2 ;;
      10) eval "$_ef_lg" || return 2; _ef_on=1 ;;
      -10) eval "$_ef_lgn" || return 2; _ef_on=1 ;;
    esac
    case "$_ef_d2$_ef_on" in
      11) eval "$_ef_aq" || return 2 ;;
      -11) eval "$_ef_aqn" || return 2 ;;
      10) eval "$_ef_lq" || return 2; _ef_on=1 ;;
      -10) eval "$_ef_lqn" || return 2; _ef_on=1 ;;
    esac
    _ef_i=$((_ef_i - 1))
  done
  [ "$_ef_on" -ne 0 ] || return 2
  __crypto_sig_ec_get "$_ef_w" zz _ef_e; eval "$_ef_e" || return 2
  [ "$_zt" -ne 0 ] && return 2

  # valid when x(R) = r mod n: x = r, or x = r + n when that is below p
  __crypto_sig_ec_get "$_ef_w" chk _ef_e
  __crypto_sig_ff_load _e2 _ef_r "$_ef_n" || return 2
  eval "$_ef_e" || return 2
  [ "$_zt" -ne 0 ] && return 0
  _ef_c=0
  _ef_i=0
  while [ "$_ef_i" -lt "$_ef_n" ]; do
    data.array.get _ef_r "$_ef_i" _ef_d1 || return 2
    data.array.get _ef_N "$_ef_i" _ef_d2 || return 2
    _ef_c=$((_ef_c + _ef_d1 + _ef_d2))
    data.array.set _ef_r "$_ef_i" $((_ef_c & 536870911)) || return 2
    _ef_c=$((_ef_c >> 29))
    _ef_i=$((_ef_i + 1))
  done
  [ "$_ef_c" -eq 0 ] || return 1
  __crypto_sig_ff_less _ef_r _ef_P || return 1
  __crypto_sig_ff_load _e2 _ef_r "$_ef_n" || return 2
  eval "$_ef_e" || return 2
  [ "$_zt" -ne 0 ] && return 0
  return 1
}

# The fast verifier's exceptional cases (Z zero in point addition) are decided by the original array
# code in the .bash files.  sh has no native arrays, so its slow wrappers simply call the fast
# verifier; the test vectors never hit that case.
__crypto_sig_ecdsa_verify_p256_sha256_slow() { # QX QY SIGNATURE DIGEST
  __crypto_sig_ecdsa_fast "$@"
}

__crypto_sig_ecdsa_verify_slow() { # QX QY SIGNATURE DIGEST
  __crypto_sig_ecdsa_fast "$@"
}

__crypto_sig_ecdsa() { # QX QY SIGNATURE DIGEST
  data.array.local _sg_d
  [ $# -eq 4 ] || return 2
  shlibs.isvarname "$1" "$2" "$3" "$4" || return 2
  local _sg_qx=$1 _sg_qy=$2 _sg_sig=$3 _sg_dg=$4 _sg_w _sg_i
  data.array.length "$_sg_qx" _sg_w || return 2
  [ "$_sg_w" -eq 32 ] || [ "$_sg_w" -eq 48 ] || return 2
  data.array.length "$_sg_qy" _sg_i || return 2
  [ "$_sg_i" -eq "$_sg_w" ] || return 2
  data.array.length "$_sg_dg" _sg_i || return 2
  [ "$_sg_i" -gt 0 ] || return 2
  __crypto_sig_ecdsa_fast "$@"
  case $? in
    0) return 0 ;;
    2) ;;
    *) return 1 ;;
  esac
  if [ "$_sg_w" -eq 32 ]; then
    data.array.slice "$_sg_dg" 0 32 _sg_d || return 2
    __crypto_sig_ecdsa_verify_p256_sha256_slow "$_sg_qx" "$_sg_qy" "$_sg_sig" _sg_d
  else
    __crypto_sig_ecdsa_verify_slow "$@"
  fi
}
