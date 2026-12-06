# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See ecdsa.  bash 4.3+.
# Every bash: 3.2 to 4.2 run the versions of the nameref functions at the end of this file.

shlibs.import crypto.sig._common crypto.asn1.der_read data.bytes.fromhex data.array.slice data.array.local

__crypto_sig_ecdsa() { # QX QY SIGNATURE DIGEST
  (($# == 4)) || return 2
  local -n _sg_qxn=$1 _sg_qyn=$2 _sg_sign=$3 _sg_dgn=$4
  data.array.local _sg_qx _sg_qy _sg_sig _sg_dg _sg_d
  data.array.slice _sg_qxn 0 '' _sg_qx
  data.array.slice _sg_qyn 0 '' _sg_qy
  data.array.slice _sg_sign 0 '' _sg_sig
  data.array.slice _sg_dgn 0 '' _sg_dg
  local _sg_w=${#_sg_qx[@]}
  (( (_sg_w == 32 || _sg_w == 48) && ${#_sg_qy[@]} == _sg_w && ${#_sg_dg[@]} > 0 )) || return 2
  __crypto_sig_ecdsa_fast _sg_qx _sg_qy _sg_sig _sg_dg
  case $? in 0) return 0 ;; 2) ;; *) return 1 ;; esac
  # undecided: the original array code decides (see the comment above __crypto_sig_ecdsa_fast)
  if ((_sg_w == 32)); then
    data.array.slice _sg_dg 0 32 _sg_d
    __crypto_sig_ecdsa_verify_p256_sha256_slow _sg_qx _sg_qy _sg_sig _sg_d
  else
    __crypto_sig_ecdsa_verify_slow _sg_qx _sg_qy _sg_sig _sg_dg
  fi
}

# The checks proper are __crypto_sig_ecdsa_fast (below); these two "_slow" functions are the original
# array code, used only when the fast code meets an exceptional case of the point arithmetic.
# P-256 affine inputs and Jacobian outputs use Montgomery-domain coordinates.
__crypto_sig_p256_double() { # X Y Z OUT_X OUT_Y OUT_Z
  local -n _pd_x=$1 _pd_y=$2 _pd_z=$3 _pd_ox=$4 _pd_oy=$5 _pd_oz=$6
  data.array.local delta gamma beta alpha t1 t2 x3 y3 z3 c8 c4
  data.array.local one=("${__CRYPTO_SIG_MOD_ONE[@]}")
  data.array.local p256_b=("${__CRYPTO_SIG_P256_B[@]}")
  data.array.local zero=(); for ((i=0;i<__CRYPTO_SIG_MOD_LIMBS;i++)); do zero+=(0); done
  __crypto_sig_mod_mul_mont _pd_z _pd_z delta
  __crypto_sig_mod_mul_mont _pd_y _pd_y gamma
  __crypto_sig_mod_mul_mont _pd_x gamma beta
  __crypto_sig_mod_sub_mont _pd_x delta t1
  __crypto_sig_mod_add_mont _pd_x delta t2
  __crypto_sig_mod_mul_mont t1 t2 alpha
  __crypto_sig_mod_add_mont alpha alpha t1; __crypto_sig_mod_add_mont t1 alpha alpha
  __crypto_sig_mod_mul_mont alpha alpha x3
  __crypto_sig_mod_add_mont beta beta t1; __crypto_sig_mod_add_mont t1 t1 t2
  __crypto_sig_mod_add_mont t2 t2 t2
  __crypto_sig_mod_sub_mont x3 t2 x3
  __crypto_sig_mod_add_mont _pd_y _pd_z t1; __crypto_sig_mod_mul_mont t1 t1 z3
  __crypto_sig_mod_sub_mont z3 gamma z3; __crypto_sig_mod_sub_mont z3 delta z3
  __crypto_sig_mod_add_mont beta beta t1; __crypto_sig_mod_add_mont t1 t1 t2
  __crypto_sig_mod_sub_mont t2 x3 t2; __crypto_sig_mod_mul_mont alpha t2 y3
  __crypto_sig_mod_mul_mont gamma gamma c8
  for ((i=0;i<3;i++)); do __crypto_sig_mod_add_mont c8 c8 t1; c8=("${t1[@]}"); done
  __crypto_sig_mod_sub_mont y3 c8 y3
  _pd_ox=("${x3[@]}"); _pd_oy=("${y3[@]}"); _pd_oz=("${z3[@]}")
}

__crypto_sig_p256_add_affine() { # X Y Z QX QY OUT_X OUT_Y OUT_Z
  local -n _pa_x=$1 _pa_y=$2 _pa_z=$3 _pa_qx=$4 _pa_qy=$5 _pa_ox=$6 _pa_oy=$7 _pa_oz=$8
  data.array.local z2 z3 u2 s2 h hh four_hh j r v x3 y3 z3out t1 t2 t3
  __crypto_sig_mod_mul_mont _pa_z _pa_z z2
  __crypto_sig_mod_mul_mont z2 _pa_z z3
  __crypto_sig_mod_mul_mont _pa_qx z2 u2
  __crypto_sig_mod_mul_mont _pa_qy z3 s2
  __crypto_sig_mod_sub_mont u2 _pa_x h
  __crypto_sig_mod_sub_mont s2 _pa_y r
  if __crypto_sig_bn_is_zero h; then
    if __crypto_sig_bn_is_zero r; then
      __crypto_sig_p256_double _pa_x _pa_y _pa_z _pa_ox _pa_oy _pa_oz
    else
      _pa_ox=(); _pa_oy=(); _pa_oz=()
    fi
    return 0
  fi
  __crypto_sig_mod_mul_mont h h hh
  __crypto_sig_mod_add_mont hh hh four_hh; __crypto_sig_mod_add_mont four_hh four_hh four_hh
  __crypto_sig_mod_mul_mont h four_hh j
  __crypto_sig_mod_add_mont r r r
  __crypto_sig_mod_mul_mont _pa_x four_hh v
  __crypto_sig_mod_mul_mont r r x3
  __crypto_sig_mod_sub_mont x3 j x3
  __crypto_sig_mod_add_mont v v t1; __crypto_sig_mod_sub_mont x3 t1 x3
  __crypto_sig_mod_sub_mont v x3 t1; __crypto_sig_mod_mul_mont r t1 y3
  __crypto_sig_mod_mul_mont _pa_y j t2; __crypto_sig_mod_add_mont t2 t2 t2; __crypto_sig_mod_sub_mont y3 t2 y3
  __crypto_sig_mod_add_mont _pa_z h t1; __crypto_sig_mod_mul_mont t1 t1 z3out
  __crypto_sig_mod_sub_mont z3out z2 z3out; __crypto_sig_mod_sub_mont z3out hh z3out
  _pa_ox=("${x3[@]}"); _pa_oy=("${y3[@]}"); _pa_oz=("${z3out[@]}")
}

# Compute U1*G + U2*Q with Shamir's trick. The previous implementation ran
# two independent 256/384-bit scalar multiplications. Sharing the doublings
# matters in Bash, where each field operation is relatively expensive.
__crypto_sig_bytes_naf() { # SCALAR_BYTES OUT_DIGITS (LSB first; digits -1, 0, 1)
  local -n _naf_in=$1 _naf_out=$2
  local _naf_i _naf_v _naf_carry _naf_nonzero _naf_digit
  data.array.local _naf_work=(0 "${_naf_in[@]}")
  _naf_out=()
  while :; do
    _naf_nonzero=0
    for _naf_v in "${_naf_work[@]}"; do ((_naf_v)) && { _naf_nonzero=1; break; }; done
    ((_naf_nonzero)) || break
    _naf_v=${_naf_work[${#_naf_work[@]}-1]}
    _naf_digit=0
    if ((_naf_v&1)); then
      if (((_naf_v&3)==1)); then
        _naf_digit=1; _naf_carry=1
        for ((_naf_i=${#_naf_work[@]}-1;_naf_i>=0 && _naf_carry;_naf_i--)); do
          _naf_v=$((${_naf_work[_naf_i]}-_naf_carry))
          if ((_naf_v<0)); then _naf_work[_naf_i]=255; else _naf_work[_naf_i]=$_naf_v; _naf_carry=0; fi
        done
      else
        _naf_digit=-1; _naf_carry=1
        for ((_naf_i=${#_naf_work[@]}-1;_naf_i>=0 && _naf_carry;_naf_i--)); do
          _naf_v=$((${_naf_work[_naf_i]}+_naf_carry)); _naf_work[_naf_i]=$((_naf_v&255)); _naf_carry=$((_naf_v>>8))
        done
        ((_naf_carry)) && _naf_work=("$_naf_carry" "${_naf_work[@]}")
      fi
    fi
    _naf_out+=("$_naf_digit")
    _naf_carry=0
    for ((_naf_i=0;_naf_i<${#_naf_work[@]};_naf_i++)); do
      _naf_v=$((_naf_carry*256+_naf_work[_naf_i])); _naf_work[_naf_i]=$((_naf_v>>1)); _naf_carry=$((_naf_v&1))
    done
  done
}

__crypto_sig_p256_jacobian_to_affine() { # X_M Y_M Z_M OUT_X_M OUT_Y_M
  local -n _ja_x=$1 _ja_y=$2 _ja_z=$3 _ja_outx=$4 _ja_outy=$5
  data.array.local _ja_z_normal=() _ja_inv_normal=() _ja_inv=() _ja_inv2=() _ja_inv3=()
  __crypto_sig_mod_from_mont _ja_z _ja_z_normal
  __crypto_sig_bn_mod_inverse_binary _ja_z_normal __CRYPTO_SIG_MODULUS _ja_inv_normal || return 1
  __crypto_sig_mod_to_mont _ja_inv_normal _ja_inv
  __crypto_sig_mod_mul_mont _ja_inv _ja_inv _ja_inv2
  __crypto_sig_mod_mul_mont _ja_inv2 _ja_inv _ja_inv3
  __crypto_sig_mod_mul_mont _ja_x _ja_inv2 _ja_outx
  __crypto_sig_mod_mul_mont _ja_y _ja_inv3 _ja_outy
}

__crypto_sig_p256_jacobian_pair_to_affine() { # X1_M Y1_M Z_M X2_M Y2_M OUT_X1_M OUT_Y1_M OUT_X2_M OUT_Y2_M
  local -n _jp_x1=$1 _jp_y1=$2 _jp_z=$3 _jp_x2=$4 _jp_y2=$5 _jp_ox1=$6 _jp_oy1=$7 _jp_ox2=$8 _jp_oy2=$9
  data.array.local _jp_z_normal=() _jp_inv_normal=() _jp_inv=() _jp_inv2=() _jp_inv3=()
  __crypto_sig_mod_from_mont _jp_z _jp_z_normal
  __crypto_sig_bn_mod_inverse_binary _jp_z_normal __CRYPTO_SIG_MODULUS _jp_inv_normal || return 1
  __crypto_sig_mod_to_mont _jp_inv_normal _jp_inv
  __crypto_sig_mod_mul_mont _jp_inv _jp_inv _jp_inv2
  __crypto_sig_mod_mul_mont _jp_inv2 _jp_inv _jp_inv3
  __crypto_sig_mod_mul_mont _jp_x1 _jp_inv2 _jp_ox1
  __crypto_sig_mod_mul_mont _jp_y1 _jp_inv3 _jp_oy1
  __crypto_sig_mod_mul_mont _jp_x2 _jp_inv2 _jp_ox2
  __crypto_sig_mod_mul_mont _jp_y2 _jp_inv3 _jp_oy2
}

# Use joint signed-digit multiplication: one point doubling per bit, with
# sparse signed additions and precomputed G+Q/G-Q for paired nonzero digits.
__crypto_sig_p256_joint_mul_gq() { # U1_BYTES U2_BYTES GX_M GY_M QX_M QY_M OUT_X_M OUT_Z_M
  local -n _jm_u1=$1 _jm_u2=$2 _jm_gx=$3 _jm_gy=$4 _jm_qx=$5 _jm_qy=$6 _jm_outx=$7 _jm_outz=$8
  local _jm_i _jm_top _jm_d1 _jm_d2 _jm_slot
  data.array.local _jm_n1=() _jm_n2=() _jm_neg_gy=() _jm_neg_qy=() _jm_sumx=() _jm_sumy=() _jm_sumz=()
  data.array.local _jm_diffx=() _jm_diffy=() _jm_diffz=() _jm_neg_sumy=() _jm_neg_diffy=() _jm_zero=()
  data.array.local _jm_tx=() _jm_ty=() _jm_tz=() _jm_sumax=() _jm_sumay=() _jm_diffax=() _jm_diffay=()
  data.array.local _jm_x=() _jm_y=() _jm_z=() _jm_addx=() _jm_addy=()
  __crypto_sig_bytes_naf _jm_u1 _jm_n1; __crypto_sig_bytes_naf _jm_u2 _jm_n2
  _jm_top=${#_jm_n1[@]}; ((${#_jm_n2[@]}>_jm_top)) && _jm_top=${#_jm_n2[@]}
  for ((_jm_i=0;_jm_i<__CRYPTO_SIG_MOD_LIMBS;_jm_i++)); do _jm_zero+=(0); done
  __crypto_sig_mod_sub_mont _jm_zero _jm_gy _jm_neg_gy
  __crypto_sig_mod_sub_mont _jm_zero _jm_qy _jm_neg_qy

  # G+Q
  _jm_sumx=("${_jm_gx[@]}"); _jm_sumy=("${_jm_gy[@]}"); _jm_sumz=("${__CRYPTO_SIG_MOD_R[@]}")
  __crypto_sig_p256_add_affine _jm_sumx _jm_sumy _jm_sumz _jm_qx _jm_qy _jm_tx _jm_ty _jm_tz
  _jm_sumx=("${_jm_tx[@]}"); _jm_sumy=("${_jm_ty[@]}"); _jm_sumz=("${_jm_tz[@]}")

  # G-Q
  _jm_diffx=("${_jm_gx[@]}"); _jm_diffy=("${_jm_gy[@]}"); _jm_diffz=("${__CRYPTO_SIG_MOD_R[@]}")
  __crypto_sig_p256_add_affine _jm_diffx _jm_diffy _jm_diffz _jm_qx _jm_neg_qy _jm_tx _jm_ty _jm_tz
  _jm_diffx=("${_jm_tx[@]}"); _jm_diffy=("${_jm_ty[@]}"); _jm_diffz=("${_jm_tz[@]}")
  if ((${#_jm_sumz[@]} && ${#_jm_diffz[@]})) && __crypto_sig_limbs_eq _jm_sumz _jm_diffz; then
    __crypto_sig_p256_jacobian_pair_to_affine _jm_sumx _jm_sumy _jm_sumz _jm_diffx _jm_diffy _jm_sumax _jm_sumay _jm_diffax _jm_diffay || return 1
  else
    if ((${#_jm_sumz[@]})); then __crypto_sig_p256_jacobian_to_affine _jm_sumx _jm_sumy _jm_sumz _jm_sumax _jm_sumay; fi
    if ((${#_jm_diffz[@]})); then __crypto_sig_p256_jacobian_to_affine _jm_diffx _jm_diffy _jm_diffz _jm_diffax _jm_diffay; fi
  fi
  __crypto_sig_mod_sub_mont _jm_zero _jm_sumay _jm_neg_sumy
  __crypto_sig_mod_sub_mont _jm_zero _jm_diffay _jm_neg_diffy

  for ((_jm_i=_jm_top-1;_jm_i>=0;_jm_i--)); do
    if ((${#_jm_z[@]})); then
      __crypto_sig_p256_double _jm_x _jm_y _jm_z _jm_tx _jm_ty _jm_tz
      _jm_x=("${_jm_tx[@]}"); _jm_y=("${_jm_ty[@]}"); _jm_z=("${_jm_tz[@]}")
    fi
    _jm_d1=0; _jm_d2=0
    ((_jm_i<${#_jm_n1[@]})) && _jm_d1=${_jm_n1[_jm_i]}
    ((_jm_i<${#_jm_n2[@]})) && _jm_d2=${_jm_n2[_jm_i]}
    ((_jm_d1 || _jm_d2)) || continue
    if ((_jm_d1 && _jm_d2)); then
      if ((_jm_d1==_jm_d2)); then _jm_addx=("${_jm_sumax[@]}"); if ((_jm_d1<0)); then _jm_addy=("${_jm_neg_sumy[@]}"); else _jm_addy=("${_jm_sumay[@]}"); fi
      else _jm_addx=("${_jm_diffax[@]}"); if ((_jm_d1<0)); then _jm_addy=("${_jm_neg_diffy[@]}"); else _jm_addy=("${_jm_diffay[@]}"); fi
      fi
      ((${#_jm_addx[@]})) || continue
    elif ((_jm_d1)); then
      _jm_addx=("${_jm_gx[@]}"); if ((_jm_d1<0)); then _jm_addy=("${_jm_neg_gy[@]}"); else _jm_addy=("${_jm_gy[@]}"); fi
    else
      _jm_addx=("${_jm_qx[@]}"); if ((_jm_d2<0)); then _jm_addy=("${_jm_neg_qy[@]}"); else _jm_addy=("${_jm_qy[@]}"); fi
    fi
    if ((${#_jm_z[@]})); then
      __crypto_sig_p256_add_affine _jm_x _jm_y _jm_z _jm_addx _jm_addy _jm_tx _jm_ty _jm_tz
      _jm_x=("${_jm_tx[@]}"); _jm_y=("${_jm_ty[@]}"); _jm_z=("${_jm_tz[@]}")
    else
      _jm_x=("${_jm_addx[@]}"); _jm_y=("${_jm_addy[@]}"); _jm_z=("${__CRYPTO_SIG_MOD_R[@]}")
    fi
  done
  ((${#_jm_z[@]})) || return 1
  _jm_outx=("${_jm_x[@]}"); _jm_outz=("${_jm_z[@]}")
}

# ECDSA only needs x(R) modulo the group order. Avoid a field inversion by
# checking X == (r or r+n) * Z^2 in Jacobian coordinates.
__crypto_sig_p256_projective_x_matches_r() { # X_M Z_M R N P
  local -n _pm_x=$1 _pm_z=$2 _pm_r=$3 _pm_n=$4 _pm_p=$5
  local cmp i v carry=0
  data.array.local z2=() rmont=() candidate=() pminusn=() rplusn=() rplusn_m=()
  __crypto_sig_mod_mul_mont _pm_z _pm_z z2
  __crypto_sig_mod_to_mont _pm_r rmont
  __crypto_sig_mod_mul_mont rmont z2 candidate
  __crypto_sig_limbs_eq _pm_x candidate && return 0
  __crypto_sig_bn_sub _pm_p _pm_n _pm_p pminusn
  __crypto_sig_bn_compare _pm_r pminusn cmp
  ((cmp<0)) || return 1
  # r+n is now known to be less than p, so modular addition is ordinary add.
  __crypto_sig_bn_add _pm_r _pm_n _pm_p rplusn
  __crypto_sig_mod_to_mont rplusn rplusn_m
  __crypto_sig_mod_mul_mont rplusn_m z2 candidate
  __crypto_sig_limbs_eq _pm_x candidate
}

__crypto_sig_ecdsa_verify_p256_sha256_slow() { # QX_BYTES QY_BYTES SIGNATURE_BYTES MESSAGE_HASH
  local -n _ev_qx_bytes=$1 _ev_qy_bytes=$2 _ev_sig=$3 _ev_hash=$4
  local tag off len next t1 t2 scheme i
  data.array.local sigseq=() sbytes=() rbytes=() tbsig=() hashbytes=() orderbytes=() pbytes=() _ev_b0=()
  data.array.local order=() prime=() r=() s=() z=() sinv=() rr ss ww zz u1 u2 u1bytes u2bytes
  data.array.local gx gy gx_limbs gy_limbs qx_limbs qy_limbs gx_m gy_m qx_m qy_m x1 y1 z1 x2 y2 z2 sumx sumy sumz zinv zinv2 affine_x affine_y
  data.array.local xbase=() ybase=() p256rminus2=()
  crypto.asn1.der_read _ev_sig 0 tag off len next || return 1; ((tag==48 && next==${#_ev_sig[@]})) || return 1
  data.array.slice _ev_sig "$off" "$len" sigseq
  crypto.asn1.der_read sigseq 0 tag off len next || return 1; ((tag==2)) || return 1
  data.array.slice sigseq "$off" "$len" rbytes
  data.array.slice rbytes 0 1 _ev_b0; [[ $_ev_b0 == 0 ]] && data.array.slice rbytes 1 '' rbytes
  crypto.asn1.der_read sigseq "$next" tag off len next || return 1; ((tag==2)) || return 1
  data.array.slice sigseq "$off" "$len" sbytes
  data.array.slice sbytes 0 1 _ev_b0; [[ $_ev_b0 == 0 ]] && data.array.slice sbytes 1 '' sbytes
  local order_hex=ffffffff00000000ffffffffffffffffbce6faada7179e84f3b9cac2fc632551
  local prime_hex=ffffffff00000001000000000000000000000000ffffffffffffffffffffffff
  data.bytes.fromhex "$order_hex" orderbytes; data.bytes.fromhex "$prime_hex" pbytes
  __crypto_sig_bn_from_bytes orderbytes order 10 || return 1
  __crypto_sig_bn_from_bytes pbytes prime 10 || return 1
  __crypto_sig_bn_from_bytes rbytes r 10 || return 1; __crypto_sig_bn_from_bytes sbytes s 10 || return 1
  __crypto_sig_bn_compare r order t1; ((t1<0)) || return 1
  __crypto_sig_bn_compare s order t1; ((t1<0)) || return 1
  __crypto_sig_bn_from_bytes "$4" z 10 || return 1
  __crypto_sig_mod_activate order || return 1
  __crypto_sig_bn_mod_inverse_binary s order sinv || return 1
  __crypto_sig_mod_to_mont sinv ww
  __crypto_sig_mod_to_mont z zz; __crypto_sig_mod_to_mont r rr
  __crypto_sig_mod_mul_mont zz ww u1; __crypto_sig_mod_mul_mont rr ww u2
  __crypto_sig_mod_from_mont u1 u1; __crypto_sig_mod_from_mont u2 u2
  __crypto_sig_int_to_bytes u1 u1bytes 32; __crypto_sig_int_to_bytes u2 u2bytes 32
  data.bytes.fromhex 6b17d1f2e12c4247f8bce6e563a440f277037d812deb33a0f4a13945d898c296 gx
  data.bytes.fromhex 4fe342e2fe1a7f9b8ee7eb4a7c0f9e162bce33576b315ececbb6406837bf51f5 gy
  data.array.local bbytes=()
  data.bytes.fromhex 5ac635d8aa3a93e7b3ebbd55769886bc651d06b0cc53b0f63bce3c3e27d2604b bbytes
  __crypto_sig_bn_from_bytes "$1" qx_limbs 10 || return 1; __crypto_sig_bn_from_bytes "$2" qy_limbs 10 || return 1
  __crypto_sig_bn_from_bytes gx gx_limbs 10 || return 1; __crypto_sig_bn_from_bytes gy gy_limbs 10 || return 1
  __crypto_sig_mod_activate prime || return 1
  __crypto_sig_mod_to_mont gx_limbs gx_m; __crypto_sig_mod_to_mont gy_limbs gy_m; __crypto_sig_mod_to_mont qx_limbs qx_m; __crypto_sig_mod_to_mont qy_limbs qy_m
  # Check that the public point is on P-256.
  data.array.local lhs rhs x2m x3m three_x b_m t
  __crypto_sig_mod_mul_mont qy_m qy_m lhs
  __crypto_sig_mod_mul_mont qx_m qx_m x2m; __crypto_sig_mod_mul_mont x2m qx_m x3m
  __crypto_sig_mod_add_mont qx_m qx_m t; __crypto_sig_mod_add_mont t qx_m three_x
  __crypto_sig_mod_sub_mont x3m three_x rhs
  __crypto_sig_bn_from_bytes bbytes b_m 10; __crypto_sig_mod_to_mont b_m b_m
  __crypto_sig_mod_add_mont rhs b_m rhs
  __crypto_sig_limbs_eq lhs rhs || return 1
  data.array.local point_x_m=() point_z_m=()
  __crypto_sig_p256_joint_mul_gq u1bytes u2bytes gx_m gy_m qx_m qy_m point_x_m point_z_m || return 1
  __crypto_sig_p256_projective_x_matches_r point_x_m point_z_m r order prime
}

__crypto_sig_ecdsa_verify_slow() { # QX_BYTES QY_BYTES SIGNATURE_BYTES MESSAGE_HASH
  local -n _ev_qx_bytes=$1 _ev_qy_bytes=$2 _ev_sig=$3 _ev_hash=$4
  local tag off len next t1 width limbs order_hex prime_hex b_hex gx_hex gy_hex pexp_hex
  width=${#_ev_qx_bytes[@]}; limbs=$(((width*8+25)/26))
  data.array.local sigseq=() sbytes=() rbytes=() tbsig=() hashbytes=() orderbytes=() pbytes=() _ev_b0=()
  data.array.local order=() prime=() r=() s=() z=() sinv=() rr ss ww zz u1 u2 u1bytes u2bytes
  data.array.local gx gy gx_limbs gy_limbs qx_limbs qy_limbs gx_m gy_m qx_m qy_m x1 y1 z1 x2 y2 z2 sumx sumy sumz zinv zinv2 affine_x affine_y
  data.array.local bbytes=() xbase=() ybase=() p256rminus2=()
  case $width in
    32)
      order_hex=ffffffff00000000ffffffffffffffffbce6faada7179e84f3b9cac2fc632551
      prime_hex=ffffffff00000001000000000000000000000000ffffffffffffffffffffffff
      b_hex=5ac635d8aa3a93e7b3ebbd55769886bc651d06b0cc53b0f63bce3c3e27d2604b
      gx_hex=6b17d1f2e12c4247f8bce6e563a440f277037d812deb33a0f4a13945d898c296
      gy_hex=4fe342e2fe1a7f9b8ee7eb4a7c0f9e162bce33576b315ececbb6406837bf51f5
      pexp_hex=ffffffff00000001000000000000000000000000fffffffffffffffffffffffd ;;
    48)
      order_hex=ffffffffffffffffffffffffffffffffffffffffffffffffc7634d81f4372ddf581a0db248b0a77aecec196accc52973
      prime_hex=fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffeffffffff0000000000000000ffffffff
      b_hex=b3312fa7e23ee7e4988e056be3f82d19181d9c6efe8141120314088f5013875ac656398d8a2ed19d2a85c8edd3ec2aef
      gx_hex=aa87ca22be8b05378eb1c71ef320ad746e1d3b628ba79b9859f741e082542a385502f25dbf55296c3a545e3872760ab7
      gy_hex=3617de4a96262c6f5d9e98bf9292dc29f8f41dbd289a147ce9da3113b5f0b8c00a60b1ce1d7e819d7a431d7c90ea0e5f
      pexp_hex=fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffeffffffff0000000000000000fffffffd ;;
    *) return 1 ;;
  esac
  crypto.asn1.der_read _ev_sig 0 tag off len next || return 1; ((tag==48 && next==${#_ev_sig[@]})) || return 1
  data.array.slice _ev_sig "$off" "$len" sigseq
  crypto.asn1.der_read sigseq 0 tag off len next || return 1; ((tag==2)) || return 1
  data.array.slice sigseq "$off" "$len" rbytes
  data.array.slice rbytes 0 1 _ev_b0; [[ $_ev_b0 == 0 ]] && data.array.slice rbytes 1 '' rbytes
  crypto.asn1.der_read sigseq "$next" tag off len next || return 1; ((tag==2)) || return 1
  data.array.slice sigseq "$off" "$len" sbytes
  data.array.slice sbytes 0 1 _ev_b0; [[ $_ev_b0 == 0 ]] && data.array.slice sbytes 1 '' sbytes
  data.bytes.fromhex "$order_hex" orderbytes; data.bytes.fromhex "$prime_hex" pbytes
  __crypto_sig_bn_from_bytes orderbytes order "$limbs" || return 1
  __crypto_sig_bn_from_bytes pbytes prime "$limbs" || return 1
  __crypto_sig_bn_from_bytes rbytes r "$limbs" || return 1; __crypto_sig_bn_from_bytes sbytes s "$limbs" || return 1
  __crypto_sig_bn_compare r order t1; ((t1<0)) || return 1
  __crypto_sig_bn_compare s order t1; ((t1<0)) || return 1
  data.array.slice _ev_hash 0 "$width" hashbytes
  __crypto_sig_bn_from_bytes hashbytes z "$limbs" || return 1
  __crypto_sig_bn_compare z order t1; ((t1<0)) || __crypto_sig_bn_sub z order order z
  __crypto_sig_mod_activate order || return 1
  __crypto_sig_bn_mod_inverse_binary s order sinv || return 1
  __crypto_sig_mod_to_mont sinv ww
  __crypto_sig_mod_to_mont z zz; __crypto_sig_mod_to_mont r rr
  __crypto_sig_mod_mul_mont zz ww u1; __crypto_sig_mod_mul_mont rr ww u2
  __crypto_sig_mod_from_mont u1 u1; __crypto_sig_mod_from_mont u2 u2
  __crypto_sig_int_to_bytes u1 u1bytes "$width"; __crypto_sig_int_to_bytes u2 u2bytes "$width"
  data.bytes.fromhex "$gx_hex" gx; data.bytes.fromhex "$gy_hex" gy; data.bytes.fromhex "$b_hex" bbytes
  __crypto_sig_bn_from_bytes "$1" qx_limbs "$limbs" || return 1; __crypto_sig_bn_from_bytes "$2" qy_limbs "$limbs" || return 1
  __crypto_sig_bn_from_bytes gx gx_limbs "$limbs" || return 1; __crypto_sig_bn_from_bytes gy gy_limbs "$limbs" || return 1
  __crypto_sig_mod_activate prime || return 1
  __crypto_sig_mod_to_mont gx_limbs gx_m; __crypto_sig_mod_to_mont gy_limbs gy_m; __crypto_sig_mod_to_mont qx_limbs qx_m; __crypto_sig_mod_to_mont qy_limbs qy_m
  # Check that the public point is on P-256 or P-384 (both have a=-3).
  data.array.local lhs rhs x2m x3m three_x b_m t
  __crypto_sig_mod_mul_mont qy_m qy_m lhs
  __crypto_sig_mod_mul_mont qx_m qx_m x2m; __crypto_sig_mod_mul_mont x2m qx_m x3m
  __crypto_sig_mod_add_mont qx_m qx_m t; __crypto_sig_mod_add_mont t qx_m three_x
  __crypto_sig_mod_sub_mont x3m three_x rhs
  __crypto_sig_bn_from_bytes bbytes b_m "$limbs"; __crypto_sig_mod_to_mont b_m b_m
  __crypto_sig_mod_add_mont rhs b_m rhs
  __crypto_sig_limbs_eq lhs rhs || return 1
  data.array.local point_x_m=() point_z_m=()
  __crypto_sig_p256_joint_mul_gq u1bytes u2bytes gx_m gy_m qx_m qy_m point_x_m point_z_m || return 1
  __crypto_sig_p256_projective_x_matches_r point_x_m point_z_m r order prime
}

# ---------------------------------------------------------------------------
# ECDSA on P-256 and P-384 with the fast arithmetic
# ---------------------------------------------------------------------------
#
# Limbs of 29 bits: 10 for P-256 (R = 2^290), 14 for P-384 (R = 2^406), which leaves R at least
# 2^22 times the prime, far more than the lazy values below need.  All of it is generated once per
# curve (__crypto_sig_ec_init) and kept in __CRYPTO_SIG_EC, keyed "WIDTH:name":
#   dbl                        the point doubling, one expression
#   addg addgn addq addqn      adding G, -G, Q, -Q to the running point, one expression each
#   ldg ldgn ldq ldqn          the same when the running point is still "nothing": a copy
#   qin, zz, chk, s0, ssq, smul, su   the smaller steps (see __crypto_sig_ecdsa_fast)
#   loadp, loadn               the constants, as assignments
# The running point (X:Y:Z) is Jacobian, in Montgomery form, in the scalars _ex, _ey, _ez.
#
# Unlike the array code there is no test for the exceptional cases of the addition (adding a
# point to itself or to its negative).  They make Z zero, and Z then stays zero to the end, so
# __crypto_sig_ecdsa_fast reports "undecided" for a zero Z and the caller runs the array code, which
# handles them.  They do not happen for honest signatures.

# (bash 4.3+: an associative array; bash 3.2 to 4.2 keep the entries in scalars, __crypto_sig_ec_get/_set)
shlibs.bashbefore 4 3 || declare -Ag __CRYPTO_SIG_EC=()
__CRYPTO_SIG_EC_VARS=()

__crypto_sig_ec_init() { # WIDTH (32 or 48)
  local _ei_w=$1 _ei_p _ei_o _ei_b _ei_gx _ei_gy _ei_o2 _ei_k _ei_v _ei_s _ei_e _ei_i
  local -i _ei_n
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
  if ((${#__CRYPTO_SIG_EC_VARS[@]} == 0)); then
    for _ei_k in _ex _ey _ez _e1 _e2 _e3 _e4 _e5 _e6 _e7 _ea _eb _ed _eg _egx _egy _egn _eqx _eqy _eqn \
                 _err _erm _eone _ebm _sa _sb _sw _su _sv _sz _sr _s1 _t _q; do
      for ((_ei_i = 0; _ei_i < 14; _ei_i++)); do __CRYPTO_SIG_EC_VARS+=("$_ei_k$_ei_i"); done
    done
    __CRYPTO_SIG_EC_VARS+=(_u _c _zt)
  fi
  local "${__CRYPTO_SIG_EC_VARS[@]}"
  data.array.local _ei_bytes=() _ei_P=() _ei_N=() _ei_rm=() _ei_t=()
  local _ei_pmul _ei_psqr _ei_nmul _ei_nsqr _ei_sq= _ei_mul=
  data.bytes.fromhex "$_ei_p" _ei_bytes; __crypto_sig_ff_from_bytes _ei_bytes 29 "$_ei_n" _ei_P || return 1
  data.bytes.fromhex "$_ei_o" _ei_bytes; __crypto_sig_ff_from_bytes _ei_bytes 29 "$_ei_n" _ei_N || return 1
  # For the multiplication the prime is given as signed digits instead of limbs (the same number:
  # the sum of digit*2^(29 i)).  Both primes are a few powers of two, so that is four small
  # digits, and four terms per reduction step where the limbs would give six (P-256) or thirteen.
  #   P-256: 2^256 - 2^224 + 2^192 + 2^96 - 1       P-384: 2^384 - 2^128 - 2^96 + 2^32 - 1
  data.array.local _ei_D=(-1 0 0 512 0 0 262144 -2097152 16777216 0)
  ((_ei_n == 14)) && _ei_D=(-1 8 0 -512 -4096 0 0 0 0 0 0 0 0 128)
  __crypto_sig_ff_gen _ei_D "$_ei_n" 29 _ei_pmul _ei_psqr
  __crypto_sig_ff_gen _ei_N "$_ei_n" 29 _ei_nmul _ei_nsqr

  # -- constants of the field mod p: R^2, R (= 1 in Montgomery form), 1, G, -G, b
  __crypto_sig_ff_op _ei_sq "$_ei_psqr" _e1 _e1; __crypto_sig_ff_op _ei_mul "$_ei_pmul" _e1 _e1 _e2
  __crypto_sig_ff_r2 _ei_P "$_ei_n" 29 _ei_sq _ei_mul _e1 _e2 _ei_rm || return 1
  _ei_e=
  data.bytes.fromhex "$_ei_gx" _ei_bytes; __crypto_sig_ff_from_bytes _ei_bytes 29 "$_ei_n" _ei_t; __crypto_sig_ff_load _e3 _ei_t "$_ei_n"
  __crypto_sig_ff_op _ei_e "$_ei_pmul" _egx _e3 _e1
  _ei_e+=1; ((_ei_e))
  _ei_e=
  data.bytes.fromhex "$_ei_gy" _ei_bytes; __crypto_sig_ff_from_bytes _ei_bytes 29 "$_ei_n" _ei_t; __crypto_sig_ff_load _e3 _ei_t "$_ei_n"
  __crypto_sig_ff_op _ei_e "$_ei_pmul" _egy _e3 _e1
  __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _egn "-_egy#" 2
  _ei_e+=1; ((_ei_e))
  _ei_e=
  data.bytes.fromhex "$_ei_b" _ei_bytes; __crypto_sig_ff_from_bytes _ei_bytes 29 "$_ei_n" _ei_t; __crypto_sig_ff_load _e3 _ei_t "$_ei_n"
  __crypto_sig_ff_op _ei_e "$_ei_pmul" _ebm _e3 _e1
  _ei_e+=1; ((_ei_e))
  _ei_s=
  for ((_ei_i = 0; _ei_i < _ei_n; _ei_i++)); do
    for _ei_k in _egx _egy _egn _ebm; do _ei_v=$_ei_k$_ei_i; _ei_s+="$_ei_v=${!_ei_v},"; done
    _ei_v=_e1$_ei_i
    _ei_s+="_err$_ei_i=${!_ei_v},_erm$_ei_i=${_ei_rm[_ei_i]},_eone$_ei_i=$((_ei_i == 0)),"
  done
  __CRYPTO_SIG_EC[$_ei_w:loadp]=${_ei_s}1

  # -- constants mod the group order n: R^2
  _ei_sq= _ei_mul=
  __crypto_sig_ff_op _ei_sq "$_ei_nsqr" _sa _sa; __crypto_sig_ff_op _ei_mul "$_ei_nmul" _sa _sa _sb
  __crypto_sig_ff_r2 _ei_N "$_ei_n" 29 _ei_sq _ei_mul _sa _sb _ei_rm || return 1
  _ei_s=
  for ((_ei_i = 0; _ei_i < _ei_n; _ei_i++)); do _ei_v=_sa$_ei_i; _ei_s+="_sw$_ei_i=${!_ei_v},"; done
  __CRYPTO_SIG_EC[$_ei_w:loadn]=${_ei_s}1
  __CRYPTO_SIG_EC[$_ei_w:ssq]=${_ei_sq}1
  __CRYPTO_SIG_EC[$_ei_w:smul]=${_ei_mul}1
  # s0: _sb = s in Montgomery form (s itself in _s1), _sa = _sb.   su: u1 = z/s, u2 = r/s
  # (z in _sz, r in _sr, 1/s in Montgomery form in _sa; plain * Montgomery = plain)
  _ei_e=
  __crypto_sig_ff_op _ei_e "$_ei_nmul" _sb _s1 _sw
  for ((_ei_i = 0; _ei_i < _ei_n; _ei_i++)); do _ei_e+="_sa$_ei_i=_sb$_ei_i,"; done
  __CRYPTO_SIG_EC[$_ei_w:s0]=${_ei_e}1
  _ei_e=
  __crypto_sig_ff_op _ei_e "$_ei_nmul" _su _sz _sa; __crypto_sig_ff_op _ei_e "$_ei_nmul" _sv _sr _sa
  __CRYPTO_SIG_EC[$_ei_w:su]=${_ei_e}1
  # the bits of n-2 after the leading one (the exponent of the inversion mod n)
  data.bytes.fromhex "$_ei_o2" _ei_bytes
  _ei_s=
  for _ei_v in "${_ei_bytes[@]}"; do
    for ((_ei_i = 7; _ei_i >= 0; _ei_i--)); do _ei_s+=$((_ei_v >> _ei_i & 1)); done
  done
  _ei_s=${_ei_s#"${_ei_s%%1*}"}; __CRYPTO_SIG_EC[$_ei_w:nbits]=${_ei_s#1}

  # -- point doubling (a = -3; dbl-2001-b).  In brackets: the value is below that many p.
  # In: X, Y [18], Z [6].  Out: X, Y [18], Z [6].  A product is [2].
  _ei_e=
  __crypto_sig_ff_op  _ei_e "$_ei_psqr" _ed _ez                                # delta = Z^2
  __crypto_sig_ff_op  _ei_e "$_ei_psqr" _eg _ey                                # gamma = Y^2
  __crypto_sig_ff_op  _ei_e "$_ei_pmul" _eb _ex _eg                            # beta = X*gamma
  __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _e1 "3*(_ex#-_ed#)" 6            # 3(X - delta)     [60]
  __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _e2 "_ex#+_ed#" 0                # X + delta        [20]
  __crypto_sig_ff_op  _ei_e "$_ei_pmul" _ea _e1 _e2                            # alpha
  __crypto_sig_ff_op  _ei_e "$_ei_psqr" _e1 _ea                                # alpha^2
  __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _e2 "_ey#+_ez#" 0                # Y + Z            [24]
  __crypto_sig_ff_op  _ei_e "$_ei_psqr" _e3 _e2
  __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _ez "_e3#-_eg#-_ed#" 4           # Z3 = (Y+Z)^2 - gamma - delta   [6]
  __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _ex "_e1#-8*_eb#" 16             # X3 = alpha^2 - 8 beta          [18]
  __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _e2 "4*_eb#-_ex#" 18             # 4 beta - X3      [26]
  __crypto_sig_ff_op  _ei_e "$_ei_pmul" _e3 _ea _e2
  __crypto_sig_ff_op  _ei_e "$_ei_psqr" _e1 _eg                                # gamma^2
  __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _ey "_e3#-8*_e1#" 16             # Y3 = alpha(4 beta - X3) - 8 gamma^2   [18]
  __CRYPTO_SIG_EC[$_ei_w:dbl]=${_ei_e}1

  # -- adding an affine point (x, y), both [2] (madd-2007-bl), and the plain copy
  local _ei_ax _ei_ay
  for _ei_k in g gn q qn; do
    case $_ei_k in g) _ei_ax=_egx _ei_ay=_egy ;; gn) _ei_ax=_egx _ei_ay=_egn ;; q) _ei_ax=_eqx _ei_ay=_eqy ;; qn) _ei_ax=_eqx _ei_ay=_eqn ;; esac
    _ei_e=
    __crypto_sig_ff_op  _ei_e "$_ei_psqr" _e1 _ez                              # Z^2
    __crypto_sig_ff_op  _ei_e "$_ei_pmul" _e2 "$_ei_ax" _e1                    # U2 = x Z^2
    __crypto_sig_ff_op  _ei_e "$_ei_pmul" _e3 _e1 _ez                          # Z^3
    __crypto_sig_ff_op  _ei_e "$_ei_pmul" _e4 "$_ei_ay" _e3                    # S2 = y Z^3
    __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _e5 "_e2#-_ex#" 18             # H = U2 - X       [20]
    __crypto_sig_ff_op  _ei_e "$_ei_psqr" _e6 _e5                              # H^2
    __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _e3 "_ez#+_e5#" 0              # Z + H            [26]
    __crypto_sig_ff_op  _ei_e "$_ei_psqr" _e7 _e3
    __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _ez "_e7#-_e1#-_e6#" 4         # Z3 = (Z+H)^2 - Z^2 - H^2   [6]
    __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _e3 "4*_e6#" 0                 # I = 4 H^2        [8]
    __crypto_sig_ff_op  _ei_e "$_ei_pmul" _e7 _e5 _e3                          # J = H I
    __crypto_sig_ff_op  _ei_e "$_ei_pmul" _e2 _ex _e3                          # V = X I
    __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _e4 "2*(_e4#-_ey#)" 36         # r = 2(S2 - Y)    [40]
    __crypto_sig_ff_op  _ei_e "$_ei_psqr" _e1 _e4
    __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _ex "_e1#-_e7#-2*_e2#" 6       # X3 = r^2 - J - 2V   [8]
    __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _e3 "_e2#-_ex#" 8              # V - X3           [10]
    __crypto_sig_ff_op  _ei_e "$_ei_pmul" _e1 _e4 _e3
    __crypto_sig_ff_op  _ei_e "$_ei_pmul" _e3 _ey _e7                          # Y J
    __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _ey "_e1#-2*_e3#" 4            # Y3 = r(V - X3) - 2 Y J   [6]
    __CRYPTO_SIG_EC[$_ei_w:add$_ei_k]=${_ei_e}1
    _ei_e=
    for ((_ei_i = 0; _ei_i < _ei_n; _ei_i++)); do _ei_e+="_ex$_ei_i=$_ei_ax$_ei_i,_ey$_ei_i=$_ei_ay$_ei_i,_ez$_ei_i=_erm$_ei_i,"; done
    __CRYPTO_SIG_EC[$_ei_w:ld$_ei_k]=${_ei_e}1
  done

  # qin: Q into Montgomery form (x in _e1, y in _e2), -Q, and _zt = (y^2 = x^3 - 3x + b)
  _ei_e=
  __crypto_sig_ff_op  _ei_e "$_ei_pmul" _eqx _e1 _err
  __crypto_sig_ff_op  _ei_e "$_ei_pmul" _eqy _e2 _err
  __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _eqn "-_eqy#" 2
  __crypto_sig_ff_op  _ei_e "$_ei_psqr" _e1 _eqy
  __crypto_sig_ff_op  _ei_e "$_ei_psqr" _e2 _eqx
  __crypto_sig_ff_op  _ei_e "$_ei_pmul" _e3 _e2 _eqx
  __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _e4 "_e1#-_e3#+3*_eqx#-_ebm#" 4
  __crypto_sig_ff_zt  _ei_e "$_ei_pmul" _ei_P "$_ei_n" _e4 _eone _e6
  __CRYPTO_SIG_EC[$_ei_w:qin]=${_ei_e}1
  # zz: _zt = (Z = 0)
  _ei_e=
  __crypto_sig_ff_zt  _ei_e "$_ei_pmul" _ei_P "$_ei_n" _ez _eone _e6
  __CRYPTO_SIG_EC[$_ei_w:zz]=${_ei_e}1
  # chk: _zt = (X = c Z^2), the affine x coordinate being X/Z^2 (c, plain, in _e2)
  _ei_e=
  __crypto_sig_ff_op  _ei_e "$_ei_psqr" _e1 _ez
  __crypto_sig_ff_op  _ei_e "$_ei_pmul" _e3 _e2 _err
  __crypto_sig_ff_op  _ei_e "$_ei_pmul" _e4 _e3 _e1
  __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _e5 "_ex#-_e4#" 2
  __crypto_sig_ff_zt  _ei_e "$_ei_pmul" _ei_P "$_ei_n" _e5 _eone _e6
  __CRYPTO_SIG_EC[$_ei_w:chk]=${_ei_e}1
  __CRYPTO_SIG_EC[$_ei_w:p]=${_ei_P[*]}
  __CRYPTO_SIG_EC[$_ei_w:n]=${_ei_N[*]}
  __CRYPTO_SIG_EC[$_ei_w:limbs]=$_ei_n
}

# __crypto_sig_ff_naf LIMBS B OUT   the non-adjacent form of a number (limbs below 2^B but for the top
# one): digits -1, 0, 1, lowest first.  Digit i is bit i+1 of 3x minus bit i+1 of x.
__crypto_sig_ff_naf() {
  local -n _nf_in=$1 _nf_out=$3
  local -i _nf_b=$2 _nf_i _nf_c=0 _nf_v _nf_n=${#_nf_in[@]} _nf_mask=$(( (1 << $2) - 1 )) _nf_top
  data.array.local _nf_x=() _nf_y=() _nf_d=()
  for ((_nf_i = 0; _nf_i < _nf_n; _nf_i++)); do
    ((_nf_v = _nf_in[_nf_i] + _nf_c, _nf_c = _nf_v >> _nf_b, _nf_x[_nf_i] = _nf_v & _nf_mask, 1))
  done
  _nf_x+=("$_nf_c" 0 0); _nf_c=0
  for ((_nf_i = 0; _nf_i < _nf_n + 3; _nf_i++)); do
    ((_nf_v = 3 * _nf_x[_nf_i] + _nf_c, _nf_c = _nf_v >> _nf_b, _nf_y[_nf_i] = _nf_v & _nf_mask, 1))
  done
  _nf_top=$(( (_nf_n + 2) * _nf_b ))
  for ((_nf_i = 1; _nf_i < _nf_top; _nf_i++)); do
    _nf_d[_nf_i-1]=$(( (_nf_y[_nf_i / _nf_b] >> _nf_i % _nf_b & 1) - (_nf_x[_nf_i / _nf_b] >> _nf_i % _nf_b & 1) ))
  done
  _nf_out=("${_nf_d[@]}")
}

# __crypto_sig_ecdsa_fast QX_BYTES QY_BYTES SIGNATURE_BYTES MESSAGE_HASH
# Status 0: the signature is valid.  1: it is not.  2: undecided (an exceptional case of the
# point arithmetic): the caller must decide with the array code.
__crypto_sig_ecdsa_fast() {
  local -n _ef_qx=$1 _ef_qy=$2 _ef_sig=$3 _ef_hash=$4
  local _ef_w=${#_ef_qx[@]} _ef_e _ef_bits _ef_dbl _ef_d
  local -i _ef_n _ef_i _ef_tag _ef_off _ef_len _ef_next _ef_on=0 _ef_c
  local IFS=$' \t\n'
  ((_ef_w == 32 || _ef_w == 48)) && ((${#_ef_qy[@]} == _ef_w)) || return 1
  [[ -n ${__CRYPTO_SIG_EC[$_ef_w:limbs]:-} ]] || __crypto_sig_ec_init "$_ef_w" || return 2
  _ef_n=${__CRYPTO_SIG_EC[$_ef_w:limbs]}
  local "${__CRYPTO_SIG_EC_VARS[@]}"
  data.array.local _ef_seq=() _ef_rb=() _ef_sb=() _ef_zb=() _ef_r=() _ef_s=() _ef_z=() _ef_x=() _ef_y=()
  data.array.local _ef_P=(${__CRYPTO_SIG_EC[$_ef_w:p]}) _ef_N=(${__CRYPTO_SIG_EC[$_ef_w:n]}) _ef_u1=() _ef_u2=() _ef_n1=() _ef_n2=() _ef_zero=()

  # the signature: SEQUENCE { INTEGER r, INTEGER s }, 0 < r, s < n
  crypto.asn1.der_read _ef_sig 0 _ef_tag _ef_off _ef_len _ef_next || return 1
  ((_ef_tag == 48 && _ef_next == ${#_ef_sig[@]})) || return 1
  data.array.slice _ef_sig "$_ef_off" "$_ef_len" _ef_seq
  crypto.asn1.der_read _ef_seq 0 _ef_tag _ef_off _ef_len _ef_next || return 1; ((_ef_tag == 2)) || return 1
  data.array.slice _ef_seq "$_ef_off" "$_ef_len" _ef_rb
  crypto.asn1.der_read _ef_seq "$_ef_next" _ef_tag _ef_off _ef_len _ef_next || return 1; ((_ef_tag == 2)) || return 1
  data.array.slice _ef_seq "$_ef_off" "$_ef_len" _ef_sb
  data.array.slice _ef_hash 0 "$_ef_w" _ef_zb
  __crypto_sig_ff_from_bytes _ef_rb 29 "$_ef_n" _ef_r || return 1
  __crypto_sig_ff_from_bytes _ef_sb 29 "$_ef_n" _ef_s || return 1
  __crypto_sig_ff_from_bytes _ef_zb 29 "$_ef_n" _ef_z || return 1
  __crypto_sig_ff_from_bytes _ef_qx 29 "$_ef_n" _ef_x || return 1
  __crypto_sig_ff_from_bytes _ef_qy 29 "$_ef_n" _ef_y || return 1
  for ((_ef_i = 0; _ef_i < _ef_n; _ef_i++)); do _ef_zero[_ef_i]=0; done
  __crypto_sig_ff_less _ef_zero _ef_r && __crypto_sig_ff_less _ef_r _ef_N || return 1
  __crypto_sig_ff_less _ef_zero _ef_s && __crypto_sig_ff_less _ef_s _ef_N || return 1
  __crypto_sig_ff_less _ef_x _ef_P && __crypto_sig_ff_less _ef_y _ef_P || return 1

  # mod n: 1/s = s^(n-2), then u1 = z/s and u2 = r/s
  __crypto_sig_ff_load _s1 _ef_s "$_ef_n"; __crypto_sig_ff_load _sz _ef_z "$_ef_n"; __crypto_sig_ff_load _sr _ef_r "$_ef_n"
  local _ef_sq=${__CRYPTO_SIG_EC[$_ef_w:ssq]} _ef_mul=${__CRYPTO_SIG_EC[$_ef_w:smul]}
  _ef_e=${__CRYPTO_SIG_EC[$_ef_w:loadn]}; ((_ef_e))
  _ef_e=${__CRYPTO_SIG_EC[$_ef_w:s0]}; ((_ef_e))
  _ef_bits=${__CRYPTO_SIG_EC[$_ef_w:nbits]}
  for ((_ef_i = 0; _ef_i < ${#_ef_bits}; _ef_i++)); do
    ((_ef_sq))
    [[ ${_ef_bits:_ef_i:1} == 0 ]] || ((_ef_mul))
  done
  _ef_e=${__CRYPTO_SIG_EC[$_ef_w:su]}; ((_ef_e))
  __crypto_sig_ff_store _su "$_ef_n" _ef_u1; __crypto_sig_ff_store _sv "$_ef_n" _ef_u2
  __crypto_sig_ff_naf _ef_u1 29 _ef_n1; __crypto_sig_ff_naf _ef_u2 29 _ef_n2

  # mod p: the constants, Q (which must be on the curve), then u1*G + u2*Q
  _ef_e=${__CRYPTO_SIG_EC[$_ef_w:loadp]}; ((_ef_e))
  __crypto_sig_ff_load _e1 _ef_x "$_ef_n"; __crypto_sig_ff_load _e2 _ef_y "$_ef_n"
  _ef_e=${__CRYPTO_SIG_EC[$_ef_w:qin]}; ((_ef_e))
  ((_zt)) || return 1
  _ef_dbl=${__CRYPTO_SIG_EC[$_ef_w:dbl]}
  local _ef_ag=${__CRYPTO_SIG_EC[$_ef_w:addg]} _ef_agn=${__CRYPTO_SIG_EC[$_ef_w:addgn]} _ef_aq=${__CRYPTO_SIG_EC[$_ef_w:addq]} _ef_aqn=${__CRYPTO_SIG_EC[$_ef_w:addqn]}
  local _ef_lg=${__CRYPTO_SIG_EC[$_ef_w:ldg]} _ef_lgn=${__CRYPTO_SIG_EC[$_ef_w:ldgn]} _ef_lq=${__CRYPTO_SIG_EC[$_ef_w:ldq]} _ef_lqn=${__CRYPTO_SIG_EC[$_ef_w:ldqn]}
  for ((_ef_i = ${#_ef_n1[@]} - 1; _ef_i >= 0; _ef_i--)); do
    ((_ef_on)) && ((_ef_dbl))
    case ${_ef_n1[_ef_i]}$_ef_on in
      11) ((_ef_ag)) ;; -11) ((_ef_agn)) ;;
      10) ((_ef_lg)); _ef_on=1 ;; -10) ((_ef_lgn)); _ef_on=1 ;;
    esac
    case ${_ef_n2[_ef_i]}$_ef_on in
      11) ((_ef_aq)) ;; -11) ((_ef_aqn)) ;;
      10) ((_ef_lq)); _ef_on=1 ;; -10) ((_ef_lqn)); _ef_on=1 ;;
    esac
  done
  ((_ef_on)) || return 2
  _ef_e=${__CRYPTO_SIG_EC[$_ef_w:zz]}; ((_ef_e))
  ((_zt)) && return 2

  # valid when the x coordinate of the point is r mod n: x = r, or x = r + n when that is below p
  _ef_e=${__CRYPTO_SIG_EC[$_ef_w:chk]}
  __crypto_sig_ff_load _e2 _ef_r "$_ef_n"; ((_ef_e))
  ((_zt)) && return 0
  _ef_c=0
  for ((_ef_i = 0; _ef_i < _ef_n; _ef_i++)); do
    ((_ef_c += _ef_r[_ef_i] + _ef_N[_ef_i], _ef_r[_ef_i] = _ef_c & 536870911, _ef_c >>= 29, 1))
  done
  ((_ef_c == 0)) && __crypto_sig_ff_less _ef_r _ef_P || return 1
  __crypto_sig_ff_load _e2 _ef_r "$_ef_n"; ((_ef_e))
  ((_zt)) && return 0
  return 1
}

# ---------------------------------------------------------------------------
# bash 3.2 to 4.2 have no namerefs: the functions above that take arrays by name with "local -n"
# are defined again here, copying the arrays with eval (as the former bash 3.2 default did).
# Everything else in this file is shared by every bash.
# ---------------------------------------------------------------------------
# (imported in a command of its own: an alias expands only in code read after it)
if shlibs.bashbefore 4 3; then
shlibs.import crypto.util crypto.sig._common crypto.asn1.der_read data.bytes.fromhex
fi
if shlibs.bashbefore 4 3; then

# crypto.sig.ecdsa QX QY SIGNATURE DIGEST   check the ECDSA signature SIGNATURE (DER: SEQUENCE of the
# INTEGERs r and s, as X.509 and TLS carry it) of the message whose hash is DIGEST, made with the
# public key (QX, QY): its coordinates, 32 bytes each for P-256, 48 for P-384 (big-endian).  DIGEST is
# the hash of any length (SHA-256, SHA-384 ...); its leftmost bytes, as many as the curve's order has,
# are used (FIPS 186).  Status 0 valid; 1 invalid (a malformed signature, r or s out of range, a key not
# on the curve); 2 for not four arguments, a bad name, coordinates that are not 32 or 48 bytes, or an
# empty DIGEST.  All arguments are names of byte arrays.
#
# bash 3.2 to 4.2: a native array or a data.array.* proxy for each argument.
__crypto_sig_ecdsa() { # QX QY SIGNATURE DIGEST
  [ $# -eq 4 ] || return 2
  shlibs.isvarname "$1" "$2" "$3" "$4" || return 2
  local -a _sg_qx _sg_qy _sg_sig _sg_dg _sg_d
  __crypto_na_in "$1" _sg_qx; __crypto_na_in "$2" _sg_qy; __crypto_na_in "$3" _sg_sig; __crypto_na_in "$4" _sg_dg
  local _sg_w=${#_sg_qx[@]}
  (( (_sg_w == 32 || _sg_w == 48) && ${#_sg_qy[@]} == _sg_w && ${#_sg_dg[@]} > 0 )) || return 2
  __crypto_sig_ecdsa_fast _sg_qx _sg_qy _sg_sig _sg_dg
  case $? in 0) return 0 ;; 2) ;; *) return 1 ;; esac
  # undecided: the original array code decides (see the comment above __crypto_sig_ecdsa_fast)
  if ((_sg_w == 32)); then
    _sg_d=("${_sg_dg[@]:0:32}")
    __crypto_sig_ecdsa_verify_p256_sha256_slow _sg_qx _sg_qy _sg_sig _sg_d
  else
    __crypto_sig_ecdsa_verify_slow _sg_qx _sg_qy _sg_sig _sg_dg
  fi
}

# The checks proper are __crypto_sig_ecdsa_fast (below); these two "_slow" functions are the original
# array code, used only when the fast code meets an exceptional case of the point arithmetic.
# P-256 affine inputs and Jacobian outputs use Montgomery-domain coordinates.
__crypto_sig_p256_double() { # X Y Z OUT_X OUT_Y OUT_Z
  eval "local -a _pd_x=(\"\${$1[@]}\")"
  eval "local -a _pd_y=(\"\${$2[@]}\")"
  eval "local -a _pd_z=(\"\${$3[@]}\")"
  eval "local -a _pd_ox=(\"\${$4[@]}\")"
  eval "local -a _pd_oy=(\"\${$5[@]}\")"
  eval "local -a _pd_oz=(\"\${$6[@]}\")"
  local -a delta gamma beta alpha t1 t2 x3 y3 z3 c8 c4
  local -a one=("${__CRYPTO_SIG_MOD_ONE[@]}")
  local -a p256_b=("${__CRYPTO_SIG_P256_B[@]}")
  local -a zero=(); for ((i=0;i<__CRYPTO_SIG_MOD_LIMBS;i++)); do zero+=(0); done
  __crypto_sig_mod_mul_mont _pd_z _pd_z delta
  __crypto_sig_mod_mul_mont _pd_y _pd_y gamma
  __crypto_sig_mod_mul_mont _pd_x gamma beta
  __crypto_sig_mod_sub_mont _pd_x delta t1
  __crypto_sig_mod_add_mont _pd_x delta t2
  __crypto_sig_mod_mul_mont t1 t2 alpha
  __crypto_sig_mod_add_mont alpha alpha t1; __crypto_sig_mod_add_mont t1 alpha alpha
  __crypto_sig_mod_mul_mont alpha alpha x3
  __crypto_sig_mod_add_mont beta beta t1; __crypto_sig_mod_add_mont t1 t1 t2
  __crypto_sig_mod_add_mont t2 t2 t2
  __crypto_sig_mod_sub_mont x3 t2 x3
  __crypto_sig_mod_add_mont _pd_y _pd_z t1; __crypto_sig_mod_mul_mont t1 t1 z3
  __crypto_sig_mod_sub_mont z3 gamma z3; __crypto_sig_mod_sub_mont z3 delta z3
  __crypto_sig_mod_add_mont beta beta t1; __crypto_sig_mod_add_mont t1 t1 t2
  __crypto_sig_mod_sub_mont t2 x3 t2; __crypto_sig_mod_mul_mont alpha t2 y3
  __crypto_sig_mod_mul_mont gamma gamma c8
  for ((i=0;i<3;i++)); do __crypto_sig_mod_add_mont c8 c8 t1; c8=("${t1[@]}"); done
  __crypto_sig_mod_sub_mont y3 c8 y3
  _pd_ox=("${x3[@]}"); _pd_oy=("${y3[@]}"); _pd_oz=("${z3[@]}")
  local __sig_rc=$?
  eval "$1=(\"\${_pd_x[@]}\")"
  eval "$2=(\"\${_pd_y[@]}\")"
  eval "$3=(\"\${_pd_z[@]}\")"
  eval "$4=(\"\${_pd_ox[@]}\")"
  eval "$5=(\"\${_pd_oy[@]}\")"
  eval "$6=(\"\${_pd_oz[@]}\")"
  return $__sig_rc
}

__crypto_sig_p256_add_affine() { # X Y Z QX QY OUT_X OUT_Y OUT_Z
  eval "local -a _pa_x=(\"\${$1[@]}\")"
  eval "local -a _pa_y=(\"\${$2[@]}\")"
  eval "local -a _pa_z=(\"\${$3[@]}\")"
  eval "local -a _pa_qx=(\"\${$4[@]}\")"
  eval "local -a _pa_qy=(\"\${$5[@]}\")"
  eval "local -a _pa_ox=(\"\${$6[@]}\")"
  eval "local -a _pa_oy=(\"\${$7[@]}\")"
  eval "local -a _pa_oz=(\"\${$8[@]}\")"
  local -a z2 z3 u2 s2 h hh four_hh j r v x3 y3 z3out t1 t2 t3
  __crypto_sig_mod_mul_mont _pa_z _pa_z z2
  __crypto_sig_mod_mul_mont z2 _pa_z z3
  __crypto_sig_mod_mul_mont _pa_qx z2 u2
  __crypto_sig_mod_mul_mont _pa_qy z3 s2
  __crypto_sig_mod_sub_mont u2 _pa_x h
  __crypto_sig_mod_sub_mont s2 _pa_y r
  if __crypto_sig_bn_is_zero h; then
    if __crypto_sig_bn_is_zero r; then
      __crypto_sig_p256_double _pa_x _pa_y _pa_z _pa_ox _pa_oy _pa_oz
    else
      _pa_ox=(); _pa_oy=(); _pa_oz=()
    fi
  eval "$1=(\"\${_pa_x[@]}\")"
  eval "$2=(\"\${_pa_y[@]}\")"
  eval "$3=(\"\${_pa_z[@]}\")"
  eval "$4=(\"\${_pa_qx[@]}\")"
  eval "$5=(\"\${_pa_qy[@]}\")"
  eval "$6=(\"\${_pa_ox[@]}\")"
  eval "$7=(\"\${_pa_oy[@]}\")"
  eval "$8=(\"\${_pa_oz[@]}\")"
    return 0
  fi
  __crypto_sig_mod_mul_mont h h hh
  __crypto_sig_mod_add_mont hh hh four_hh; __crypto_sig_mod_add_mont four_hh four_hh four_hh
  __crypto_sig_mod_mul_mont h four_hh j
  __crypto_sig_mod_add_mont r r r
  __crypto_sig_mod_mul_mont _pa_x four_hh v
  __crypto_sig_mod_mul_mont r r x3
  __crypto_sig_mod_sub_mont x3 j x3
  __crypto_sig_mod_add_mont v v t1; __crypto_sig_mod_sub_mont x3 t1 x3
  __crypto_sig_mod_sub_mont v x3 t1; __crypto_sig_mod_mul_mont r t1 y3
  __crypto_sig_mod_mul_mont _pa_y j t2; __crypto_sig_mod_add_mont t2 t2 t2; __crypto_sig_mod_sub_mont y3 t2 y3
  __crypto_sig_mod_add_mont _pa_z h t1; __crypto_sig_mod_mul_mont t1 t1 z3out
  __crypto_sig_mod_sub_mont z3out z2 z3out; __crypto_sig_mod_sub_mont z3out hh z3out
  _pa_ox=("${x3[@]}"); _pa_oy=("${y3[@]}"); _pa_oz=("${z3out[@]}")
  local __sig_rc=$?
  eval "$1=(\"\${_pa_x[@]}\")"
  eval "$2=(\"\${_pa_y[@]}\")"
  eval "$3=(\"\${_pa_z[@]}\")"
  eval "$4=(\"\${_pa_qx[@]}\")"
  eval "$5=(\"\${_pa_qy[@]}\")"
  eval "$6=(\"\${_pa_ox[@]}\")"
  eval "$7=(\"\${_pa_oy[@]}\")"
  eval "$8=(\"\${_pa_oz[@]}\")"
  return $__sig_rc
}

# Compute U1*G + U2*Q with Shamir's trick. The previous implementation ran
# two independent 256/384-bit scalar multiplications. Sharing the doublings
# matters in Bash, where each field operation is relatively expensive.
__crypto_sig_bytes_naf() { # SCALAR_BYTES OUT_DIGITS (LSB first; digits -1, 0, 1)
  eval "local -a _naf_in=(\"\${$1[@]}\")"
  eval "local -a _naf_out=(\"\${$2[@]}\")"
  local _naf_i _naf_v _naf_carry _naf_nonzero _naf_digit
  local -a _naf_work=(0 "${_naf_in[@]}")
  _naf_out=()
  while :; do
    _naf_nonzero=0
    for _naf_v in "${_naf_work[@]}"; do ((_naf_v)) && { _naf_nonzero=1; break; }; done
    ((_naf_nonzero)) || break
    _naf_v=${_naf_work[${#_naf_work[@]}-1]}
    _naf_digit=0
    if ((_naf_v&1)); then
      if (((_naf_v&3)==1)); then
        _naf_digit=1; _naf_carry=1
        for ((_naf_i=${#_naf_work[@]}-1;_naf_i>=0 && _naf_carry;_naf_i--)); do
          _naf_v=$((${_naf_work[_naf_i]}-_naf_carry))
          if ((_naf_v<0)); then _naf_work[_naf_i]=255; else _naf_work[_naf_i]=$_naf_v; _naf_carry=0; fi
        done
      else
        _naf_digit=-1; _naf_carry=1
        for ((_naf_i=${#_naf_work[@]}-1;_naf_i>=0 && _naf_carry;_naf_i--)); do
          _naf_v=$((${_naf_work[_naf_i]}+_naf_carry)); _naf_work[_naf_i]=$((_naf_v&255)); _naf_carry=$((_naf_v>>8))
        done
        ((_naf_carry)) && _naf_work=("$_naf_carry" "${_naf_work[@]}")
      fi
    fi
    _naf_out+=("$_naf_digit")
    _naf_carry=0
    for ((_naf_i=0;_naf_i<${#_naf_work[@]};_naf_i++)); do
      _naf_v=$((_naf_carry*256+_naf_work[_naf_i])); _naf_work[_naf_i]=$((_naf_v>>1)); _naf_carry=$((_naf_v&1))
    done
  done
  local __sig_rc=$?
  eval "$1=(\"\${_naf_in[@]}\")"
  eval "$2=(\"\${_naf_out[@]}\")"
  return $__sig_rc
}

__crypto_sig_p256_jacobian_to_affine() { # X_M Y_M Z_M OUT_X_M OUT_Y_M
  eval "local -a _ja_x=(\"\${$1[@]}\")"
  eval "local -a _ja_y=(\"\${$2[@]}\")"
  eval "local -a _ja_z=(\"\${$3[@]}\")"
  eval "local -a _ja_outx=(\"\${$4[@]}\")"
  eval "local -a _ja_outy=(\"\${$5[@]}\")"
  local -a _ja_z_normal=() _ja_inv_normal=() _ja_inv=() _ja_inv2=() _ja_inv3=()
  __crypto_sig_mod_from_mont _ja_z _ja_z_normal
  __crypto_sig_bn_mod_inverse_binary _ja_z_normal __CRYPTO_SIG_MODULUS _ja_inv_normal || return 1
  __crypto_sig_mod_to_mont _ja_inv_normal _ja_inv
  __crypto_sig_mod_mul_mont _ja_inv _ja_inv _ja_inv2
  __crypto_sig_mod_mul_mont _ja_inv2 _ja_inv _ja_inv3
  __crypto_sig_mod_mul_mont _ja_x _ja_inv2 _ja_outx
  __crypto_sig_mod_mul_mont _ja_y _ja_inv3 _ja_outy
  local __sig_rc=$?
  eval "$1=(\"\${_ja_x[@]}\")"
  eval "$2=(\"\${_ja_y[@]}\")"
  eval "$3=(\"\${_ja_z[@]}\")"
  eval "$4=(\"\${_ja_outx[@]}\")"
  eval "$5=(\"\${_ja_outy[@]}\")"
  return $__sig_rc
}

__crypto_sig_p256_jacobian_pair_to_affine() { # X1_M Y1_M Z_M X2_M Y2_M OUT_X1_M OUT_Y1_M OUT_X2_M OUT_Y2_M
  eval "local -a _jp_x1=(\"\${$1[@]}\")"
  eval "local -a _jp_y1=(\"\${$2[@]}\")"
  eval "local -a _jp_z=(\"\${$3[@]}\")"
  eval "local -a _jp_x2=(\"\${$4[@]}\")"
  eval "local -a _jp_y2=(\"\${$5[@]}\")"
  eval "local -a _jp_ox1=(\"\${$6[@]}\")"
  eval "local -a _jp_oy1=(\"\${$7[@]}\")"
  eval "local -a _jp_ox2=(\"\${$8[@]}\")"
  eval "local -a _jp_oy2=(\"\${$9[@]}\")"
  local -a _jp_z_normal=() _jp_inv_normal=() _jp_inv=() _jp_inv2=() _jp_inv3=()
  __crypto_sig_mod_from_mont _jp_z _jp_z_normal
  __crypto_sig_bn_mod_inverse_binary _jp_z_normal __CRYPTO_SIG_MODULUS _jp_inv_normal || return 1
  __crypto_sig_mod_to_mont _jp_inv_normal _jp_inv
  __crypto_sig_mod_mul_mont _jp_inv _jp_inv _jp_inv2
  __crypto_sig_mod_mul_mont _jp_inv2 _jp_inv _jp_inv3
  __crypto_sig_mod_mul_mont _jp_x1 _jp_inv2 _jp_ox1
  __crypto_sig_mod_mul_mont _jp_y1 _jp_inv3 _jp_oy1
  __crypto_sig_mod_mul_mont _jp_x2 _jp_inv2 _jp_ox2
  __crypto_sig_mod_mul_mont _jp_y2 _jp_inv3 _jp_oy2
  local __sig_rc=$?
  eval "$1=(\"\${_jp_x1[@]}\")"
  eval "$2=(\"\${_jp_y1[@]}\")"
  eval "$3=(\"\${_jp_z[@]}\")"
  eval "$4=(\"\${_jp_x2[@]}\")"
  eval "$5=(\"\${_jp_y2[@]}\")"
  eval "$6=(\"\${_jp_ox1[@]}\")"
  eval "$7=(\"\${_jp_oy1[@]}\")"
  eval "$8=(\"\${_jp_ox2[@]}\")"
  eval "$9=(\"\${_jp_oy2[@]}\")"
  return $__sig_rc
}

# Use joint signed-digit multiplication: one point doubling per bit, with
# sparse signed additions and precomputed G+Q/G-Q for paired nonzero digits.
__crypto_sig_p256_joint_mul_gq() { # U1_BYTES U2_BYTES GX_M GY_M QX_M QY_M OUT_X_M OUT_Z_M
  eval "local -a _jm_u1=(\"\${$1[@]}\")"
  eval "local -a _jm_u2=(\"\${$2[@]}\")"
  eval "local -a _jm_gx=(\"\${$3[@]}\")"
  eval "local -a _jm_gy=(\"\${$4[@]}\")"
  eval "local -a _jm_qx=(\"\${$5[@]}\")"
  eval "local -a _jm_qy=(\"\${$6[@]}\")"
  eval "local -a _jm_outx=(\"\${$7[@]}\")"
  eval "local -a _jm_outz=(\"\${$8[@]}\")"
  local _jm_i _jm_top _jm_d1 _jm_d2 _jm_slot
  local -a _jm_n1=() _jm_n2=() _jm_neg_gy=() _jm_neg_qy=() _jm_sumx=() _jm_sumy=() _jm_sumz=()
  local -a _jm_diffx=() _jm_diffy=() _jm_diffz=() _jm_neg_sumy=() _jm_neg_diffy=() _jm_zero=()
  local -a _jm_tx=() _jm_ty=() _jm_tz=() _jm_sumax=() _jm_sumay=() _jm_diffax=() _jm_diffay=()
  local -a _jm_x=() _jm_y=() _jm_z=() _jm_addx=() _jm_addy=()
  __crypto_sig_bytes_naf _jm_u1 _jm_n1; __crypto_sig_bytes_naf _jm_u2 _jm_n2
  _jm_top=${#_jm_n1[@]}; ((${#_jm_n2[@]}>_jm_top)) && _jm_top=${#_jm_n2[@]}
  for ((_jm_i=0;_jm_i<__CRYPTO_SIG_MOD_LIMBS;_jm_i++)); do _jm_zero+=(0); done
  __crypto_sig_mod_sub_mont _jm_zero _jm_gy _jm_neg_gy
  __crypto_sig_mod_sub_mont _jm_zero _jm_qy _jm_neg_qy

  # G+Q
  _jm_sumx=("${_jm_gx[@]}"); _jm_sumy=("${_jm_gy[@]}"); _jm_sumz=("${__CRYPTO_SIG_MOD_R[@]}")
  __crypto_sig_p256_add_affine _jm_sumx _jm_sumy _jm_sumz _jm_qx _jm_qy _jm_tx _jm_ty _jm_tz
  _jm_sumx=("${_jm_tx[@]}"); _jm_sumy=("${_jm_ty[@]}"); _jm_sumz=("${_jm_tz[@]}")

  # G-Q
  _jm_diffx=("${_jm_gx[@]}"); _jm_diffy=("${_jm_gy[@]}"); _jm_diffz=("${__CRYPTO_SIG_MOD_R[@]}")
  __crypto_sig_p256_add_affine _jm_diffx _jm_diffy _jm_diffz _jm_qx _jm_neg_qy _jm_tx _jm_ty _jm_tz
  _jm_diffx=("${_jm_tx[@]}"); _jm_diffy=("${_jm_ty[@]}"); _jm_diffz=("${_jm_tz[@]}")
  if ((${#_jm_sumz[@]} && ${#_jm_diffz[@]})) && __crypto_sig_limbs_eq _jm_sumz _jm_diffz; then
    __crypto_sig_p256_jacobian_pair_to_affine _jm_sumx _jm_sumy _jm_sumz _jm_diffx _jm_diffy _jm_sumax _jm_sumay _jm_diffax _jm_diffay || return 1
  else
    if ((${#_jm_sumz[@]})); then __crypto_sig_p256_jacobian_to_affine _jm_sumx _jm_sumy _jm_sumz _jm_sumax _jm_sumay; fi
    if ((${#_jm_diffz[@]})); then __crypto_sig_p256_jacobian_to_affine _jm_diffx _jm_diffy _jm_diffz _jm_diffax _jm_diffay; fi
  fi
  __crypto_sig_mod_sub_mont _jm_zero _jm_sumay _jm_neg_sumy
  __crypto_sig_mod_sub_mont _jm_zero _jm_diffay _jm_neg_diffy

  for ((_jm_i=_jm_top-1;_jm_i>=0;_jm_i--)); do
    if ((${#_jm_z[@]})); then
      __crypto_sig_p256_double _jm_x _jm_y _jm_z _jm_tx _jm_ty _jm_tz
      _jm_x=("${_jm_tx[@]}"); _jm_y=("${_jm_ty[@]}"); _jm_z=("${_jm_tz[@]}")
    fi
    _jm_d1=0; _jm_d2=0
    ((_jm_i<${#_jm_n1[@]})) && _jm_d1=${_jm_n1[_jm_i]}
    ((_jm_i<${#_jm_n2[@]})) && _jm_d2=${_jm_n2[_jm_i]}
    ((_jm_d1 || _jm_d2)) || continue
    if ((_jm_d1 && _jm_d2)); then
      if ((_jm_d1==_jm_d2)); then _jm_addx=("${_jm_sumax[@]}"); if ((_jm_d1<0)); then _jm_addy=("${_jm_neg_sumy[@]}"); else _jm_addy=("${_jm_sumay[@]}"); fi
      else _jm_addx=("${_jm_diffax[@]}"); if ((_jm_d1<0)); then _jm_addy=("${_jm_neg_diffy[@]}"); else _jm_addy=("${_jm_diffay[@]}"); fi
      fi
      ((${#_jm_addx[@]})) || continue
    elif ((_jm_d1)); then
      _jm_addx=("${_jm_gx[@]}"); if ((_jm_d1<0)); then _jm_addy=("${_jm_neg_gy[@]}"); else _jm_addy=("${_jm_gy[@]}"); fi
    else
      _jm_addx=("${_jm_qx[@]}"); if ((_jm_d2<0)); then _jm_addy=("${_jm_neg_qy[@]}"); else _jm_addy=("${_jm_qy[@]}"); fi
    fi
    if ((${#_jm_z[@]})); then
      __crypto_sig_p256_add_affine _jm_x _jm_y _jm_z _jm_addx _jm_addy _jm_tx _jm_ty _jm_tz
      _jm_x=("${_jm_tx[@]}"); _jm_y=("${_jm_ty[@]}"); _jm_z=("${_jm_tz[@]}")
    else
      _jm_x=("${_jm_addx[@]}"); _jm_y=("${_jm_addy[@]}"); _jm_z=("${__CRYPTO_SIG_MOD_R[@]}")
    fi
  done
  ((${#_jm_z[@]})) || return 1
  _jm_outx=("${_jm_x[@]}"); _jm_outz=("${_jm_z[@]}")
  local __sig_rc=$?
  eval "$1=(\"\${_jm_u1[@]}\")"
  eval "$2=(\"\${_jm_u2[@]}\")"
  eval "$3=(\"\${_jm_gx[@]}\")"
  eval "$4=(\"\${_jm_gy[@]}\")"
  eval "$5=(\"\${_jm_qx[@]}\")"
  eval "$6=(\"\${_jm_qy[@]}\")"
  eval "$7=(\"\${_jm_outx[@]}\")"
  eval "$8=(\"\${_jm_outz[@]}\")"
  return $__sig_rc
}

# ECDSA only needs x(R) modulo the group order. Avoid a field inversion by
# checking X == (r or r+n) * Z^2 in Jacobian coordinates.
__crypto_sig_p256_projective_x_matches_r() { # X_M Z_M R N P
  eval "local -a _pm_x=(\"\${$1[@]}\")"
  eval "local -a _pm_z=(\"\${$2[@]}\")"
  eval "local -a _pm_r=(\"\${$3[@]}\")"
  eval "local -a _pm_n=(\"\${$4[@]}\")"
  eval "local -a _pm_p=(\"\${$5[@]}\")"
  local cmp i v carry=0
  local -a z2=() rmont=() candidate=() pminusn=() rplusn=() rplusn_m=()
  __crypto_sig_mod_mul_mont _pm_z _pm_z z2
  __crypto_sig_mod_to_mont _pm_r rmont
  __crypto_sig_mod_mul_mont rmont z2 candidate
  __crypto_sig_limbs_eq _pm_x candidate && return 0
  __crypto_sig_bn_sub _pm_p _pm_n _pm_p pminusn
  __crypto_sig_bn_compare _pm_r pminusn cmp
  ((cmp<0)) || return 1
  # r+n is now known to be less than p, so modular addition is ordinary add.
  __crypto_sig_bn_add _pm_r _pm_n _pm_p rplusn
  __crypto_sig_mod_to_mont rplusn rplusn_m
  __crypto_sig_mod_mul_mont rplusn_m z2 candidate
  __crypto_sig_limbs_eq _pm_x candidate
  local __sig_rc=$?
  eval "$1=(\"\${_pm_x[@]}\")"
  eval "$2=(\"\${_pm_z[@]}\")"
  eval "$3=(\"\${_pm_r[@]}\")"
  eval "$4=(\"\${_pm_n[@]}\")"
  eval "$5=(\"\${_pm_p[@]}\")"
  return $__sig_rc
}

__crypto_sig_ecdsa_verify_p256_sha256_slow() { # QX_BYTES QY_BYTES SIGNATURE_BYTES MESSAGE_HASH
  eval "local -a _ev_qx_bytes=(\"\${$1[@]}\")"
  eval "local -a _ev_qy_bytes=(\"\${$2[@]}\")"
  eval "local -a _ev_sig=(\"\${$3[@]}\")"
  eval "local -a _ev_hash=(\"\${$4[@]}\")"
  local tag off len next t1 t2 scheme i
  local -a sigseq=() sbytes=() rbytes=() tbsig=() hashbytes=() orderbytes=() pbytes=()
  local -a order=() prime=() r=() s=() z=() sinv=() rr ss ww zz u1 u2 u1bytes u2bytes
  local -a gx gy gx_limbs gy_limbs qx_limbs qy_limbs gx_m gy_m qx_m qy_m x1 y1 z1 x2 y2 z2 sumx sumy sumz zinv zinv2 affine_x affine_y
  local -a xbase=() ybase=() p256rminus2=()
  crypto.asn1.der_read _ev_sig 0 tag off len next || return 1; ((tag==48 && next==${#_ev_sig[@]})) || return 1
  sigseq=("${_ev_sig[@]:$off:$len}")
  crypto.asn1.der_read sigseq 0 tag off len next || return 1; ((tag==2)) || return 1
  rbytes=("${sigseq[@]:$off:$len}"); [[ ${rbytes[0]} == 0 ]] && rbytes=("${rbytes[@]:1}")
  crypto.asn1.der_read sigseq "$next" tag off len next || return 1; ((tag==2)) || return 1
  sbytes=("${sigseq[@]:$off:$len}"); [[ ${sbytes[0]} == 0 ]] && sbytes=("${sbytes[@]:1}")
  local order_hex=ffffffff00000000ffffffffffffffffbce6faada7179e84f3b9cac2fc632551
  local prime_hex=ffffffff00000001000000000000000000000000ffffffffffffffffffffffff
  __crypto_na_fromhex "$order_hex" orderbytes; __crypto_na_fromhex "$prime_hex" pbytes
  __crypto_sig_bn_from_bytes orderbytes order 10 || return 1
  __crypto_sig_bn_from_bytes pbytes prime 10 || return 1
  __crypto_sig_bn_from_bytes rbytes r 10 || return 1; __crypto_sig_bn_from_bytes sbytes s 10 || return 1
  __crypto_sig_bn_compare r order t1; ((t1<0)) || return 1
  __crypto_sig_bn_compare s order t1; ((t1<0)) || return 1
  __crypto_sig_bn_from_bytes "$4" z 10 || return 1
  __crypto_sig_mod_activate order || return 1
  __crypto_sig_bn_mod_inverse_binary s order sinv || return 1
  __crypto_sig_mod_to_mont sinv ww
  __crypto_sig_mod_to_mont z zz; __crypto_sig_mod_to_mont r rr
  __crypto_sig_mod_mul_mont zz ww u1; __crypto_sig_mod_mul_mont rr ww u2
  __crypto_sig_mod_from_mont u1 u1; __crypto_sig_mod_from_mont u2 u2
  __crypto_sig_int_to_bytes u1 u1bytes 32; __crypto_sig_int_to_bytes u2 u2bytes 32
  __crypto_na_fromhex 6b17d1f2e12c4247f8bce6e563a440f277037d812deb33a0f4a13945d898c296 gx
  __crypto_na_fromhex 4fe342e2fe1a7f9b8ee7eb4a7c0f9e162bce33576b315ececbb6406837bf51f5 gy
  local -a bbytes=()
  __crypto_na_fromhex 5ac635d8aa3a93e7b3ebbd55769886bc651d06b0cc53b0f63bce3c3e27d2604b bbytes
  __crypto_sig_bn_from_bytes "$1" qx_limbs 10 || return 1; __crypto_sig_bn_from_bytes "$2" qy_limbs 10 || return 1
  __crypto_sig_bn_from_bytes gx gx_limbs 10 || return 1; __crypto_sig_bn_from_bytes gy gy_limbs 10 || return 1
  __crypto_sig_mod_activate prime || return 1
  __crypto_sig_mod_to_mont gx_limbs gx_m; __crypto_sig_mod_to_mont gy_limbs gy_m; __crypto_sig_mod_to_mont qx_limbs qx_m; __crypto_sig_mod_to_mont qy_limbs qy_m
  # Check that the public point is on P-256.
  local -a lhs rhs x2m x3m three_x b_m t
  __crypto_sig_mod_mul_mont qy_m qy_m lhs
  __crypto_sig_mod_mul_mont qx_m qx_m x2m; __crypto_sig_mod_mul_mont x2m qx_m x3m
  __crypto_sig_mod_add_mont qx_m qx_m t; __crypto_sig_mod_add_mont t qx_m three_x
  __crypto_sig_mod_sub_mont x3m three_x rhs
  __crypto_sig_bn_from_bytes bbytes b_m 10; __crypto_sig_mod_to_mont b_m b_m
  __crypto_sig_mod_add_mont rhs b_m rhs
  __crypto_sig_limbs_eq lhs rhs || return 1
  local -a point_x_m=() point_z_m=()
  __crypto_sig_p256_joint_mul_gq u1bytes u2bytes gx_m gy_m qx_m qy_m point_x_m point_z_m || return 1
  __crypto_sig_p256_projective_x_matches_r point_x_m point_z_m r order prime
  local __sig_rc=$?
  eval "$1=(\"\${_ev_qx_bytes[@]}\")"
  eval "$2=(\"\${_ev_qy_bytes[@]}\")"
  eval "$3=(\"\${_ev_sig[@]}\")"
  eval "$4=(\"\${_ev_hash[@]}\")"
  return $__sig_rc
}

__crypto_sig_ecdsa_verify_slow() { # QX_BYTES QY_BYTES SIGNATURE_BYTES MESSAGE_HASH
  eval "local -a _ev_qx_bytes=(\"\${$1[@]}\")"
  eval "local -a _ev_qy_bytes=(\"\${$2[@]}\")"
  eval "local -a _ev_sig=(\"\${$3[@]}\")"
  eval "local -a _ev_hash=(\"\${$4[@]}\")"
  local tag off len next t1 width limbs order_hex prime_hex b_hex gx_hex gy_hex pexp_hex
  width=${#_ev_qx_bytes[@]}; limbs=$(((width*8+25)/26))
  local -a sigseq=() sbytes=() rbytes=() tbsig=() hashbytes=() orderbytes=() pbytes=()
  local -a order=() prime=() r=() s=() z=() sinv=() rr ss ww zz u1 u2 u1bytes u2bytes
  local -a gx gy gx_limbs gy_limbs qx_limbs qy_limbs gx_m gy_m qx_m qy_m x1 y1 z1 x2 y2 z2 sumx sumy sumz zinv zinv2 affine_x affine_y
  local -a bbytes=() xbase=() ybase=() p256rminus2=()
  case $width in
    32)
      order_hex=ffffffff00000000ffffffffffffffffbce6faada7179e84f3b9cac2fc632551
      prime_hex=ffffffff00000001000000000000000000000000ffffffffffffffffffffffff
      b_hex=5ac635d8aa3a93e7b3ebbd55769886bc651d06b0cc53b0f63bce3c3e27d2604b
      gx_hex=6b17d1f2e12c4247f8bce6e563a440f277037d812deb33a0f4a13945d898c296
      gy_hex=4fe342e2fe1a7f9b8ee7eb4a7c0f9e162bce33576b315ececbb6406837bf51f5
      pexp_hex=ffffffff00000001000000000000000000000000fffffffffffffffffffffffd ;;
    48)
      order_hex=ffffffffffffffffffffffffffffffffffffffffffffffffc7634d81f4372ddf581a0db248b0a77aecec196accc52973
      prime_hex=fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffeffffffff0000000000000000ffffffff
      b_hex=b3312fa7e23ee7e4988e056be3f82d19181d9c6efe8141120314088f5013875ac656398d8a2ed19d2a85c8edd3ec2aef
      gx_hex=aa87ca22be8b05378eb1c71ef320ad746e1d3b628ba79b9859f741e082542a385502f25dbf55296c3a545e3872760ab7
      gy_hex=3617de4a96262c6f5d9e98bf9292dc29f8f41dbd289a147ce9da3113b5f0b8c00a60b1ce1d7e819d7a431d7c90ea0e5f
      pexp_hex=fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffeffffffff0000000000000000fffffffd ;;
    *) return 1 ;;
  esac
  crypto.asn1.der_read _ev_sig 0 tag off len next || return 1; ((tag==48 && next==${#_ev_sig[@]})) || return 1
  sigseq=("${_ev_sig[@]:$off:$len}")
  crypto.asn1.der_read sigseq 0 tag off len next || return 1; ((tag==2)) || return 1
  rbytes=("${sigseq[@]:$off:$len}"); [[ ${rbytes[0]} == 0 ]] && rbytes=("${rbytes[@]:1}")
  crypto.asn1.der_read sigseq "$next" tag off len next || return 1; ((tag==2)) || return 1
  sbytes=("${sigseq[@]:$off:$len}"); [[ ${sbytes[0]} == 0 ]] && sbytes=("${sbytes[@]:1}")
  __crypto_na_fromhex "$order_hex" orderbytes; __crypto_na_fromhex "$prime_hex" pbytes
  __crypto_sig_bn_from_bytes orderbytes order "$limbs" || return 1
  __crypto_sig_bn_from_bytes pbytes prime "$limbs" || return 1
  __crypto_sig_bn_from_bytes rbytes r "$limbs" || return 1; __crypto_sig_bn_from_bytes sbytes s "$limbs" || return 1
  __crypto_sig_bn_compare r order t1; ((t1<0)) || return 1
  __crypto_sig_bn_compare s order t1; ((t1<0)) || return 1
  hashbytes=("${_ev_hash[@]:0:width}")
  __crypto_sig_bn_from_bytes hashbytes z "$limbs" || return 1
  __crypto_sig_bn_compare z order t1; ((t1<0)) || __crypto_sig_bn_sub z order order z
  __crypto_sig_mod_activate order || return 1
  __crypto_sig_bn_mod_inverse_binary s order sinv || return 1
  __crypto_sig_mod_to_mont sinv ww
  __crypto_sig_mod_to_mont z zz; __crypto_sig_mod_to_mont r rr
  __crypto_sig_mod_mul_mont zz ww u1; __crypto_sig_mod_mul_mont rr ww u2
  __crypto_sig_mod_from_mont u1 u1; __crypto_sig_mod_from_mont u2 u2
  __crypto_sig_int_to_bytes u1 u1bytes "$width"; __crypto_sig_int_to_bytes u2 u2bytes "$width"
  __crypto_na_fromhex "$gx_hex" gx; __crypto_na_fromhex "$gy_hex" gy; __crypto_na_fromhex "$b_hex" bbytes
  __crypto_sig_bn_from_bytes "$1" qx_limbs "$limbs" || return 1; __crypto_sig_bn_from_bytes "$2" qy_limbs "$limbs" || return 1
  __crypto_sig_bn_from_bytes gx gx_limbs "$limbs" || return 1; __crypto_sig_bn_from_bytes gy gy_limbs "$limbs" || return 1
  __crypto_sig_mod_activate prime || return 1
  __crypto_sig_mod_to_mont gx_limbs gx_m; __crypto_sig_mod_to_mont gy_limbs gy_m; __crypto_sig_mod_to_mont qx_limbs qx_m; __crypto_sig_mod_to_mont qy_limbs qy_m
  # Check that the public point is on P-256 or P-384 (both have a=-3).
  local -a lhs rhs x2m x3m three_x b_m t
  __crypto_sig_mod_mul_mont qy_m qy_m lhs
  __crypto_sig_mod_mul_mont qx_m qx_m x2m; __crypto_sig_mod_mul_mont x2m qx_m x3m
  __crypto_sig_mod_add_mont qx_m qx_m t; __crypto_sig_mod_add_mont t qx_m three_x
  __crypto_sig_mod_sub_mont x3m three_x rhs
  __crypto_sig_bn_from_bytes bbytes b_m "$limbs"; __crypto_sig_mod_to_mont b_m b_m
  __crypto_sig_mod_add_mont rhs b_m rhs
  __crypto_sig_limbs_eq lhs rhs || return 1
  local -a point_x_m=() point_z_m=()
  __crypto_sig_p256_joint_mul_gq u1bytes u2bytes gx_m gy_m qx_m qy_m point_x_m point_z_m || return 1
  __crypto_sig_p256_projective_x_matches_r point_x_m point_z_m r order prime
  local __sig_rc=$?
  eval "$1=(\"\${_ev_qx_bytes[@]}\")"
  eval "$2=(\"\${_ev_qy_bytes[@]}\")"
  eval "$3=(\"\${_ev_sig[@]}\")"
  eval "$4=(\"\${_ev_hash[@]}\")"
  return $__sig_rc
}

__crypto_sig_ec_set() { # WIDTH SUFFIX VALUE
  local k=${1}_$2
  k=${k//:/_}
  eval "__CRYPTO_SIG_EC_$k=\"\$3\""
}

__crypto_sig_ec_get() { # WIDTH SUFFIX OUTVAR
  local k=${1}_$2
  k=${k//:/_}
  eval "$3=\"\${__CRYPTO_SIG_EC_$k-}\""
}

__crypto_sig_ec_init() { # WIDTH (32 or 48)
  local _ei_w=$1 _ei_p _ei_o _ei_b _ei_gx _ei_gy _ei_o2 _ei_k _ei_v _ei_s _ei_e _ei_i
  local -i _ei_n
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
  if ((${#__CRYPTO_SIG_EC_VARS[@]} == 0)); then
    for _ei_k in _ex _ey _ez _e1 _e2 _e3 _e4 _e5 _e6 _e7 _ea _eb _ed _eg _egx _egy _egn _eqx _eqy _eqn \
                 _err _erm _eone _ebm _sa _sb _sw _su _sv _sz _sr _s1 _t _q; do
      for ((_ei_i = 0; _ei_i < 14; _ei_i++)); do __CRYPTO_SIG_EC_VARS+=("$_ei_k$_ei_i"); done
    done
    __CRYPTO_SIG_EC_VARS+=(_u _c _zt)
  fi
  local "${__CRYPTO_SIG_EC_VARS[@]}"
  local -a _ei_bytes=() _ei_P=() _ei_N=() _ei_rm=() _ei_t=()
  local _ei_pmul _ei_psqr _ei_nmul _ei_nsqr _ei_sq= _ei_mul=
  __crypto_na_fromhex "$_ei_p" _ei_bytes; __crypto_sig_ff_from_bytes _ei_bytes 29 "$_ei_n" _ei_P || return 1
  __crypto_na_fromhex "$_ei_o" _ei_bytes; __crypto_sig_ff_from_bytes _ei_bytes 29 "$_ei_n" _ei_N || return 1
  # For the multiplication the prime is given as signed digits instead of limbs (the same number:
  # the sum of digit*2^(29 i)).  Both primes are a few powers of two, so that is four small
  # digits, and four terms per reduction step where the limbs would give six (P-256) or thirteen.
  #   P-256: 2^256 - 2^224 + 2^192 + 2^96 - 1       P-384: 2^384 - 2^128 - 2^96 + 2^32 - 1
  local -a _ei_D=(-1 0 0 512 0 0 262144 -2097152 16777216 0)
  ((_ei_n == 14)) && _ei_D=(-1 8 0 -512 -4096 0 0 0 0 0 0 0 0 128)
  __crypto_sig_ff_gen _ei_D "$_ei_n" 29 _ei_pmul _ei_psqr
  __crypto_sig_ff_gen _ei_N "$_ei_n" 29 _ei_nmul _ei_nsqr

  # -- constants of the field mod p: R^2, R (= 1 in Montgomery form), 1, G, -G, b
  __crypto_sig_ff_op _ei_sq "$_ei_psqr" _e1 _e1; __crypto_sig_ff_op _ei_mul "$_ei_pmul" _e1 _e1 _e2
  __crypto_sig_ff_r2 _ei_P "$_ei_n" 29 _ei_sq _ei_mul _e1 _e2 _ei_rm || return 1
  _ei_e=
  __crypto_na_fromhex "$_ei_gx" _ei_bytes; __crypto_sig_ff_from_bytes _ei_bytes 29 "$_ei_n" _ei_t; __crypto_sig_ff_load _e3 _ei_t "$_ei_n"
  __crypto_sig_ff_op _ei_e "$_ei_pmul" _egx _e3 _e1
  _ei_e+=1; ((_ei_e))
  _ei_e=
  __crypto_na_fromhex "$_ei_gy" _ei_bytes; __crypto_sig_ff_from_bytes _ei_bytes 29 "$_ei_n" _ei_t; __crypto_sig_ff_load _e3 _ei_t "$_ei_n"
  __crypto_sig_ff_op _ei_e "$_ei_pmul" _egy _e3 _e1
  __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _egn "-_egy#" 2
  _ei_e+=1; ((_ei_e))
  _ei_e=
  __crypto_na_fromhex "$_ei_b" _ei_bytes; __crypto_sig_ff_from_bytes _ei_bytes 29 "$_ei_n" _ei_t; __crypto_sig_ff_load _e3 _ei_t "$_ei_n"
  __crypto_sig_ff_op _ei_e "$_ei_pmul" _ebm _e3 _e1
  _ei_e+=1; ((_ei_e))
  _ei_s=
  for ((_ei_i = 0; _ei_i < _ei_n; _ei_i++)); do
    for _ei_k in _egx _egy _egn _ebm; do _ei_v=$_ei_k$_ei_i; _ei_s+="$_ei_v=${!_ei_v},"; done
    _ei_v=_e1$_ei_i
    _ei_s+="_err$_ei_i=${!_ei_v},_erm$_ei_i=${_ei_rm[_ei_i]},_eone$_ei_i=$((_ei_i == 0)),"
  done
  __crypto_sig_ec_set "$_ei_w" loadp "${_ei_s}1"

  # -- constants mod the group order n: R^2
  _ei_sq= _ei_mul=
  __crypto_sig_ff_op _ei_sq "$_ei_nsqr" _sa _sa; __crypto_sig_ff_op _ei_mul "$_ei_nmul" _sa _sa _sb
  __crypto_sig_ff_r2 _ei_N "$_ei_n" 29 _ei_sq _ei_mul _sa _sb _ei_rm || return 1
  _ei_s=
  for ((_ei_i = 0; _ei_i < _ei_n; _ei_i++)); do _ei_v=_sa$_ei_i; _ei_s+="_sw$_ei_i=${!_ei_v},"; done
  __crypto_sig_ec_set "$_ei_w" loadn "${_ei_s}1"
  __crypto_sig_ec_set "$_ei_w" ssq "${_ei_sq}1"
  __crypto_sig_ec_set "$_ei_w" smul "${_ei_mul}1"
  # s0: _sb = s in Montgomery form (s itself in _s1), _sa = _sb.   su: u1 = z/s, u2 = r/s
  # (z in _sz, r in _sr, 1/s in Montgomery form in _sa; plain * Montgomery = plain)
  _ei_e=
  __crypto_sig_ff_op _ei_e "$_ei_nmul" _sb _s1 _sw
  for ((_ei_i = 0; _ei_i < _ei_n; _ei_i++)); do _ei_e+="_sa$_ei_i=_sb$_ei_i,"; done
  __crypto_sig_ec_set "$_ei_w" s0 "${_ei_e}1"
  _ei_e=
  __crypto_sig_ff_op _ei_e "$_ei_nmul" _su _sz _sa; __crypto_sig_ff_op _ei_e "$_ei_nmul" _sv _sr _sa
  __crypto_sig_ec_set "$_ei_w" su "${_ei_e}1"
  # the bits of n-2 after the leading one (the exponent of the inversion mod n)
  __crypto_na_fromhex "$_ei_o2" _ei_bytes
  _ei_s=
  for _ei_v in "${_ei_bytes[@]}"; do
    for ((_ei_i = 7; _ei_i >= 0; _ei_i--)); do _ei_s+=$((_ei_v >> _ei_i & 1)); done
  done
  _ei_s=${_ei_s#"${_ei_s%%1*}"}; __crypto_sig_ec_set "$_ei_w" nbits "${_ei_s#1}"

  # -- point doubling (a = -3; dbl-2001-b).  In brackets: the value is below that many p.
  # In: X, Y [18], Z [6].  Out: X, Y [18], Z [6].  A product is [2].
  _ei_e=
  __crypto_sig_ff_op  _ei_e "$_ei_psqr" _ed _ez                                # delta = Z^2
  __crypto_sig_ff_op  _ei_e "$_ei_psqr" _eg _ey                                # gamma = Y^2
  __crypto_sig_ff_op  _ei_e "$_ei_pmul" _eb _ex _eg                            # beta = X*gamma
  __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _e1 "3*(_ex#-_ed#)" 6            # 3(X - delta)     [60]
  __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _e2 "_ex#+_ed#" 0                # X + delta        [20]
  __crypto_sig_ff_op  _ei_e "$_ei_pmul" _ea _e1 _e2                            # alpha
  __crypto_sig_ff_op  _ei_e "$_ei_psqr" _e1 _ea                                # alpha^2
  __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _e2 "_ey#+_ez#" 0                # Y + Z            [24]
  __crypto_sig_ff_op  _ei_e "$_ei_psqr" _e3 _e2
  __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _ez "_e3#-_eg#-_ed#" 4           # Z3 = (Y+Z)^2 - gamma - delta   [6]
  __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _ex "_e1#-8*_eb#" 16             # X3 = alpha^2 - 8 beta          [18]
  __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _e2 "4*_eb#-_ex#" 18             # 4 beta - X3      [26]
  __crypto_sig_ff_op  _ei_e "$_ei_pmul" _e3 _ea _e2
  __crypto_sig_ff_op  _ei_e "$_ei_psqr" _e1 _eg                                # gamma^2
  __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _ey "_e3#-8*_e1#" 16             # Y3 = alpha(4 beta - X3) - 8 gamma^2   [18]
  __crypto_sig_ec_set "$_ei_w" dbl "${_ei_e}1"

  # -- adding an affine point (x, y), both [2] (madd-2007-bl), and the plain copy
  local _ei_ax _ei_ay
  for _ei_k in g gn q qn; do
    case $_ei_k in g) _ei_ax=_egx _ei_ay=_egy ;; gn) _ei_ax=_egx _ei_ay=_egn ;; q) _ei_ax=_eqx _ei_ay=_eqy ;; qn) _ei_ax=_eqx _ei_ay=_eqn ;; esac
    _ei_e=
    __crypto_sig_ff_op  _ei_e "$_ei_psqr" _e1 _ez                              # Z^2
    __crypto_sig_ff_op  _ei_e "$_ei_pmul" _e2 "$_ei_ax" _e1                    # U2 = x Z^2
    __crypto_sig_ff_op  _ei_e "$_ei_pmul" _e3 _e1 _ez                          # Z^3
    __crypto_sig_ff_op  _ei_e "$_ei_pmul" _e4 "$_ei_ay" _e3                    # S2 = y Z^3
    __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _e5 "_e2#-_ex#" 18             # H = U2 - X       [20]
    __crypto_sig_ff_op  _ei_e "$_ei_psqr" _e6 _e5                              # H^2
    __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _e3 "_ez#+_e5#" 0              # Z + H            [26]
    __crypto_sig_ff_op  _ei_e "$_ei_psqr" _e7 _e3
    __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _ez "_e7#-_e1#-_e6#" 4         # Z3 = (Z+H)^2 - Z^2 - H^2   [6]
    __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _e3 "4*_e6#" 0                 # I = 4 H^2        [8]
    __crypto_sig_ff_op  _ei_e "$_ei_pmul" _e7 _e5 _e3                          # J = H I
    __crypto_sig_ff_op  _ei_e "$_ei_pmul" _e2 _ex _e3                          # V = X I
    __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _e4 "2*(_e4#-_ey#)" 36         # r = 2(S2 - Y)    [40]
    __crypto_sig_ff_op  _ei_e "$_ei_psqr" _e1 _e4
    __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _ex "_e1#-_e7#-2*_e2#" 6       # X3 = r^2 - J - 2V   [8]
    __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _e3 "_e2#-_ex#" 8              # V - X3           [10]
    __crypto_sig_ff_op  _ei_e "$_ei_pmul" _e1 _e4 _e3
    __crypto_sig_ff_op  _ei_e "$_ei_pmul" _e3 _ey _e7                          # Y J
    __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _ey "_e1#-2*_e3#" 4            # Y3 = r(V - X3) - 2 Y J   [6]
    __crypto_sig_ec_set "$_ei_w" add$_ei_k "${_ei_e}1"
    _ei_e=
    for ((_ei_i = 0; _ei_i < _ei_n; _ei_i++)); do _ei_e+="_ex$_ei_i=$_ei_ax$_ei_i,_ey$_ei_i=$_ei_ay$_ei_i,_ez$_ei_i=_erm$_ei_i,"; done
    __crypto_sig_ec_set "$_ei_w" ld$_ei_k "${_ei_e}1"
  done

  # qin: Q into Montgomery form (x in _e1, y in _e2), -Q, and _zt = (y^2 = x^3 - 3x + b)
  _ei_e=
  __crypto_sig_ff_op  _ei_e "$_ei_pmul" _eqx _e1 _err
  __crypto_sig_ff_op  _ei_e "$_ei_pmul" _eqy _e2 _err
  __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _eqn "-_eqy#" 2
  __crypto_sig_ff_op  _ei_e "$_ei_psqr" _e1 _eqy
  __crypto_sig_ff_op  _ei_e "$_ei_psqr" _e2 _eqx
  __crypto_sig_ff_op  _ei_e "$_ei_pmul" _e3 _e2 _eqx
  __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _e4 "_e1#-_e3#+3*_eqx#-_ebm#" 4
  __crypto_sig_ff_zt  _ei_e "$_ei_pmul" _ei_P "$_ei_n" _e4 _eone _e6
  __crypto_sig_ec_set "$_ei_w" qin "${_ei_e}1"
  # zz: _zt = (Z = 0)
  _ei_e=
  __crypto_sig_ff_zt  _ei_e "$_ei_pmul" _ei_P "$_ei_n" _ez _eone _e6
  __crypto_sig_ec_set "$_ei_w" zz "${_ei_e}1"
  # chk: _zt = (X = c Z^2), the affine x coordinate being X/Z^2 (c, plain, in _e2)
  _ei_e=
  __crypto_sig_ff_op  _ei_e "$_ei_psqr" _e1 _ez
  __crypto_sig_ff_op  _ei_e "$_ei_pmul" _e3 _e2 _err
  __crypto_sig_ff_op  _ei_e "$_ei_pmul" _e4 _e3 _e1
  __crypto_sig_ff_lin _ei_e _ei_P "$_ei_n" 29 _e5 "_ex#-_e4#" 2
  __crypto_sig_ff_zt  _ei_e "$_ei_pmul" _ei_P "$_ei_n" _e5 _eone _e6
  __crypto_sig_ec_set "$_ei_w" chk "${_ei_e}1"
  __crypto_sig_ec_set "$_ei_w" p "${_ei_P[*]}"
  __crypto_sig_ec_set "$_ei_w" n "${_ei_N[*]}"
  __crypto_sig_ec_set "$_ei_w" limbs "$_ei_n"
}

# __crypto_sig_ff_naf LIMBS B OUT   the non-adjacent form of a number (limbs below 2^B but for the top
# one): digits -1, 0, 1, lowest first.  Digit i is bit i+1 of 3x minus bit i+1 of x.
__crypto_sig_ff_naf() {
  eval "local -a _nf_in=(\"\${$1[@]}\")"
  eval "local -a _nf_out=(\"\${$3[@]}\")"
  local -i _nf_b=$2 _nf_i _nf_c=0 _nf_v _nf_n=${#_nf_in[@]} _nf_mask=$(( (1 << $2) - 1 )) _nf_top
  local -a _nf_x=() _nf_y=() _nf_d=()
  for ((_nf_i = 0; _nf_i < _nf_n; _nf_i++)); do
    ((_nf_v = _nf_in[_nf_i] + _nf_c, _nf_c = _nf_v >> _nf_b, _nf_x[_nf_i] = _nf_v & _nf_mask, 1))
  done
  _nf_x+=("$_nf_c" 0 0); _nf_c=0
  for ((_nf_i = 0; _nf_i < _nf_n + 3; _nf_i++)); do
    ((_nf_v = 3 * _nf_x[_nf_i] + _nf_c, _nf_c = _nf_v >> _nf_b, _nf_y[_nf_i] = _nf_v & _nf_mask, 1))
  done
  _nf_top=$(( (_nf_n + 2) * _nf_b ))
  for ((_nf_i = 1; _nf_i < _nf_top; _nf_i++)); do
    _nf_d[_nf_i-1]=$(( (_nf_y[_nf_i / _nf_b] >> _nf_i % _nf_b & 1) - (_nf_x[_nf_i / _nf_b] >> _nf_i % _nf_b & 1) ))
  done
  _nf_out=("${_nf_d[@]}")
  local __sig_rc=$?
  eval "$1=(\"\${_nf_in[@]}\")"
  eval "$3=(\"\${_nf_out[@]}\")"
  return $__sig_rc
}

# __crypto_sig_ecdsa_fast QX_BYTES QY_BYTES SIGNATURE_BYTES MESSAGE_HASH
# Status 0: the signature is valid.  1: it is not.  2: undecided (an exceptional case of the
# point arithmetic): the caller must decide with the array code.
__crypto_sig_ecdsa_fast() {
  eval "local -a _ef_qx=(\"\${$1[@]}\")"
  eval "local -a _ef_qy=(\"\${$2[@]}\")"
  eval "local -a _ef_sig=(\"\${$3[@]}\")"
  eval "local -a _ef_hash=(\"\${$4[@]}\")"
  local _ef_w=${#_ef_qx[@]} _ef_e _ef_bits _ef_dbl _ef_d
  local _ef_n
  local -i _ef_i _ef_tag _ef_off _ef_len _ef_next _ef_on=0 _ef_c
  local IFS=$' \t\n'
  ((_ef_w == 32 || _ef_w == 48)) && ((${#_ef_qy[@]} == _ef_w)) || return 1
  __crypto_sig_ec_get "$_ef_w" limbs _ef_n
  [[ -n $_ef_n ]] || { __crypto_sig_ec_init "$_ef_w" || return 2; __crypto_sig_ec_get "$_ef_w" limbs _ef_n; }
  local "${__CRYPTO_SIG_EC_VARS[@]}"
  local -a _ef_seq=() _ef_rb=() _ef_sb=() _ef_zb=() _ef_r=() _ef_s=() _ef_z=() _ef_x=() _ef_y=()
  local _ef_pv _ef_nv
  __crypto_sig_ec_get "$_ef_w" p _ef_pv
  __crypto_sig_ec_get "$_ef_w" n _ef_nv
  local -a _ef_P=($_ef_pv) _ef_N=($_ef_nv) _ef_u1=() _ef_u2=() _ef_n1=() _ef_n2=() _ef_zero=()

  # the signature: SEQUENCE { INTEGER r, INTEGER s }, 0 < r, s < n
  crypto.asn1.der_read _ef_sig 0 _ef_tag _ef_off _ef_len _ef_next || return 1
  ((_ef_tag == 48 && _ef_next == ${#_ef_sig[@]})) || return 1
  _ef_seq=("${_ef_sig[@]:_ef_off:_ef_len}")
  crypto.asn1.der_read _ef_seq 0 _ef_tag _ef_off _ef_len _ef_next || return 1; ((_ef_tag == 2)) || return 1
  _ef_rb=("${_ef_seq[@]:_ef_off:_ef_len}")
  crypto.asn1.der_read _ef_seq "$_ef_next" _ef_tag _ef_off _ef_len _ef_next || return 1; ((_ef_tag == 2)) || return 1
  _ef_sb=("${_ef_seq[@]:_ef_off:_ef_len}")
  _ef_zb=("${_ef_hash[@]:0:_ef_w}")
  __crypto_sig_ff_from_bytes _ef_rb 29 "$_ef_n" _ef_r || return 1
  __crypto_sig_ff_from_bytes _ef_sb 29 "$_ef_n" _ef_s || return 1
  __crypto_sig_ff_from_bytes _ef_zb 29 "$_ef_n" _ef_z || return 1
  __crypto_sig_ff_from_bytes _ef_qx 29 "$_ef_n" _ef_x || return 1
  __crypto_sig_ff_from_bytes _ef_qy 29 "$_ef_n" _ef_y || return 1
  for ((_ef_i = 0; _ef_i < _ef_n; _ef_i++)); do _ef_zero[_ef_i]=0; done
  __crypto_sig_ff_less _ef_zero _ef_r && __crypto_sig_ff_less _ef_r _ef_N || return 1
  __crypto_sig_ff_less _ef_zero _ef_s && __crypto_sig_ff_less _ef_s _ef_N || return 1
  __crypto_sig_ff_less _ef_x _ef_P && __crypto_sig_ff_less _ef_y _ef_P || return 1

  # mod n: 1/s = s^(n-2), then u1 = z/s and u2 = r/s
  __crypto_sig_ff_load _s1 _ef_s "$_ef_n"; __crypto_sig_ff_load _sz _ef_z "$_ef_n"; __crypto_sig_ff_load _sr _ef_r "$_ef_n"
  local _ef_sq _ef_mul
  __crypto_sig_ec_get "$_ef_w" ssq _ef_sq
  __crypto_sig_ec_get "$_ef_w" smul _ef_mul
  __crypto_sig_ec_get "$_ef_w" loadn _ef_e; ((_ef_e))
  __crypto_sig_ec_get "$_ef_w" s0 _ef_e; ((_ef_e))
  __crypto_sig_ec_get "$_ef_w" nbits _ef_bits
  for ((_ef_i = 0; _ef_i < ${#_ef_bits}; _ef_i++)); do
    ((_ef_sq))
    [[ ${_ef_bits:_ef_i:1} == 0 ]] || ((_ef_mul))
  done
  __crypto_sig_ec_get "$_ef_w" su _ef_e; ((_ef_e))
  __crypto_sig_ff_store _su "$_ef_n" _ef_u1; __crypto_sig_ff_store _sv "$_ef_n" _ef_u2
  __crypto_sig_ff_naf _ef_u1 29 _ef_n1; __crypto_sig_ff_naf _ef_u2 29 _ef_n2

  # mod p: the constants, Q (which must be on the curve), then u1*G + u2*Q
  __crypto_sig_ec_get "$_ef_w" loadp _ef_e; ((_ef_e))
  __crypto_sig_ff_load _e1 _ef_x "$_ef_n"; __crypto_sig_ff_load _e2 _ef_y "$_ef_n"
  __crypto_sig_ec_get "$_ef_w" qin _ef_e; ((_ef_e))
  ((_zt)) || return 1
  __crypto_sig_ec_get "$_ef_w" dbl _ef_dbl
  local _ef_ag _ef_agn _ef_aq _ef_aqn
  __crypto_sig_ec_get "$_ef_w" addg _ef_ag
  __crypto_sig_ec_get "$_ef_w" addgn _ef_agn
  __crypto_sig_ec_get "$_ef_w" addq _ef_aq
  __crypto_sig_ec_get "$_ef_w" addqn _ef_aqn
  local _ef_lg _ef_lgn _ef_lq _ef_lqn
  __crypto_sig_ec_get "$_ef_w" ldg _ef_lg
  __crypto_sig_ec_get "$_ef_w" ldgn _ef_lgn
  __crypto_sig_ec_get "$_ef_w" ldq _ef_lq
  __crypto_sig_ec_get "$_ef_w" ldqn _ef_lqn
  for ((_ef_i = ${#_ef_n1[@]} - 1; _ef_i >= 0; _ef_i--)); do
    ((_ef_on)) && ((_ef_dbl))
    case ${_ef_n1[_ef_i]}$_ef_on in
      11) ((_ef_ag)) ;; -11) ((_ef_agn)) ;;
      10) ((_ef_lg)); _ef_on=1 ;; -10) ((_ef_lgn)); _ef_on=1 ;;
    esac
    case ${_ef_n2[_ef_i]}$_ef_on in
      11) ((_ef_aq)) ;; -11) ((_ef_aqn)) ;;
      10) ((_ef_lq)); _ef_on=1 ;; -10) ((_ef_lqn)); _ef_on=1 ;;
    esac
  done
  ((_ef_on)) || return 2
  __crypto_sig_ec_get "$_ef_w" zz _ef_e; ((_ef_e))
  ((_zt)) && return 2

  # valid when the x coordinate of the point is r mod n: x = r, or x = r + n when that is below p
  __crypto_sig_ec_get "$_ef_w" chk _ef_e
  __crypto_sig_ff_load _e2 _ef_r "$_ef_n"; ((_ef_e))
  ((_zt)) && return 0
  _ef_c=0
  for ((_ef_i = 0; _ef_i < _ef_n; _ef_i++)); do
    ((_ef_c += _ef_r[_ef_i] + _ef_N[_ef_i], _ef_r[_ef_i] = _ef_c & 536870911, _ef_c >>= 29, 1))
  done
  ((_ef_c == 0)) && __crypto_sig_ff_less _ef_r _ef_P || return 1
  __crypto_sig_ff_load _e2 _ef_r "$_ef_n"; ((_ef_e))
  ((_zt)) && return 0
  eval "$1=(\"\${_ef_qx[@]}\")"
  eval "$2=(\"\${_ef_qy[@]}\")"
  eval "$3=(\"\${_ef_sig[@]}\")"
  eval "$4=(\"\${_ef_hash[@]}\")"
  return 1
  local __sig_rc=$?
  eval "$1=(\"\${_ef_qx[@]}\")"
  eval "$2=(\"\${_ef_qy[@]}\")"
  eval "$3=(\"\${_ef_sig[@]}\")"
  eval "$4=(\"\${_ef_hash[@]}\")"
  return $__sig_rc
}
fi
