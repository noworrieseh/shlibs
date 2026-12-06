# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See _common.  bash 4.3+: the arithmetic of crypto.sig, internal (no public function here).
# Every bash: 3.2 to 4.2 run the versions of the nameref functions at the end of this file.

__CRYPTO_SIG_RADIX=67108864
__CRYPTO_SIG_MASK=67108863

__crypto_sig_bn_from_bytes() { # BYTE_ARRAY OUT LIMBS
  __crypto_sig_ff_from_bytes "$1" 26 "$3" "$2"
}

__crypto_sig_bn_compare() { # A B OUT
  local -n _bc_a=$1 _bc_b=$2 _bc_out=$3
  local _bc_idx _bc_cmp=0
  for ((_bc_idx=${#_bc_a[@]}-1;_bc_idx>=0;_bc_idx--)); do
    if ((_bc_a[_bc_idx] > _bc_b[_bc_idx])); then _bc_cmp=1; break; fi
    if ((_bc_a[_bc_idx] < _bc_b[_bc_idx])); then _bc_cmp=-1; break; fi
  done
  _bc_out=$_bc_cmp
}

__crypto_sig_bn_is_zero() { # A
  local -n _bz_a=$1
  local _bz_v
  for _bz_v in "${_bz_a[@]}"; do ((_bz_v==0)) || return 1; done
  return 0
}

__crypto_sig_bn_is_one() { # A
  local -n _bo_a=$1
  local _bo_i
  ((${#_bo_a[@]}>0 && _bo_a[0]==1)) || return 1
  for ((_bo_i=1;_bo_i<${#_bo_a[@]};_bo_i++)); do ((_bo_a[_bo_i]==0)) || return 1; done
}

__crypto_sig_bn_shift_right_one() { # IN OUT
  local -n _sr_in=$1 _sr_out=$2
  local _sr_i _sr_carry=0 _sr_next
  _sr_out=()
  for ((_sr_i=${#_sr_in[@]}-1;_sr_i>=0;_sr_i--)); do
    _sr_next=$((_sr_in[_sr_i]&1))
    _sr_out[_sr_i]=$(((_sr_in[_sr_i]>>1)|(_sr_carry<<25)))
    _sr_carry=$_sr_next
  done
}

# Binary extended-GCD inverse. This avoids hundreds of Montgomery
# multiplications for exponentiation by modulus-2 in the ECDSA hot path.
__crypto_sig_bn_mod_inverse_binary() { # A MODULUS OUT
  local -n _bi_a=$1 _bi_mod=$2 _bi_out=$3
  local _bi_cmp _bi_i _bi_val _bi_carry
  local -a _bi_u=("${_bi_a[@]}") _bi_v=("${_bi_mod[@]}") _bi_x1=() _bi_x2=() _bi_tmp=() _bi_sum=()
  _bi_x1=(1); for ((_bi_i=1;_bi_i<${#_bi_mod[@]};_bi_i++)); do _bi_x1+=(0); done
  _bi_x2=(); for ((_bi_i=0;_bi_i<${#_bi_mod[@]};_bi_i++)); do _bi_x2+=(0); done
  __crypto_sig_bn_is_zero _bi_u && return 1
  while ! __crypto_sig_bn_is_one _bi_u && ! __crypto_sig_bn_is_one _bi_v; do
    __crypto_sig_bn_is_zero _bi_u && return 1
    while (((_bi_u[0]&1)==0)); do
      __crypto_sig_bn_shift_right_one _bi_u _bi_tmp; _bi_u=("${_bi_tmp[@]}")
      if (((_bi_x1[0]&1)==0)); then
        __crypto_sig_bn_shift_right_one _bi_x1 _bi_tmp; _bi_x1=("${_bi_tmp[@]}")
      else
        _bi_sum=(); _bi_carry=0
        for ((_bi_i=0;_bi_i<${#_bi_mod[@]};_bi_i++)); do
          _bi_val=$((_bi_x1[_bi_i]+_bi_mod[_bi_i]+_bi_carry)); _bi_sum+=($((_bi_val&__CRYPTO_SIG_MASK))); _bi_carry=$((_bi_val>>26))
        done
        _bi_sum+=($_bi_carry); _bi_carry=0
        for ((_bi_i=${#_bi_sum[@]}-1;_bi_i>=0;_bi_i--)); do
          _bi_val=${_bi_sum[_bi_i]}; _bi_sum[_bi_i]=$(((_bi_val>>1)|(_bi_carry<<25))); _bi_carry=$((_bi_val&1))
        done
        _bi_x1=("${_bi_sum[@]:0:${#_bi_mod[@]}}")
      fi
    done
    while (((_bi_v[0]&1)==0)); do
      __crypto_sig_bn_shift_right_one _bi_v _bi_tmp; _bi_v=("${_bi_tmp[@]}")
      if (((_bi_x2[0]&1)==0)); then
        __crypto_sig_bn_shift_right_one _bi_x2 _bi_tmp; _bi_x2=("${_bi_tmp[@]}")
      else
        _bi_sum=(); _bi_carry=0
        for ((_bi_i=0;_bi_i<${#_bi_mod[@]};_bi_i++)); do
          _bi_val=$((_bi_x2[_bi_i]+_bi_mod[_bi_i]+_bi_carry)); _bi_sum+=($((_bi_val&__CRYPTO_SIG_MASK))); _bi_carry=$((_bi_val>>26))
        done
        _bi_sum+=($_bi_carry); _bi_carry=0
        for ((_bi_i=${#_bi_sum[@]}-1;_bi_i>=0;_bi_i--)); do
          _bi_val=${_bi_sum[_bi_i]}; _bi_sum[_bi_i]=$(((_bi_val>>1)|(_bi_carry<<25))); _bi_carry=$((_bi_val&1))
        done
        _bi_x2=("${_bi_sum[@]:0:${#_bi_mod[@]}}")
      fi
    done
    __crypto_sig_bn_compare _bi_u _bi_v _bi_cmp
    if ((_bi_cmp>=0)); then
      __crypto_sig_bn_sub _bi_u _bi_v _bi_mod _bi_tmp; _bi_u=("${_bi_tmp[@]}")
      __crypto_sig_bn_sub _bi_x1 _bi_x2 _bi_mod _bi_tmp; _bi_x1=("${_bi_tmp[@]}")
    else
      __crypto_sig_bn_sub _bi_v _bi_u _bi_mod _bi_tmp; _bi_v=("${_bi_tmp[@]}")
      __crypto_sig_bn_sub _bi_x2 _bi_x1 _bi_mod _bi_tmp; _bi_x2=("${_bi_tmp[@]}")
    fi
  done
  if __crypto_sig_bn_is_one _bi_u; then _bi_out=("${_bi_x1[@]}")
  elif __crypto_sig_bn_is_one _bi_v; then _bi_out=("${_bi_x2[@]}")
  else return 1
  fi
}

__crypto_sig_bn_add() { # A B MOD OUT
  local -n _ba_a=$1 _ba_b=$2 _ba_m=$3 _ba_o=$4
  local _ba_count=${#_ba_m[@]} _ba_idx _ba_v _ba_carry=0 _ba_borrow=0 _ba_cmp
  local -a s=() me=("${_ba_m[@]}" 0)
  for ((_ba_idx=0;_ba_idx<_ba_count;_ba_idx++)); do _ba_v=$((_ba_a[_ba_idx]+_ba_b[_ba_idx]+_ba_carry)); s+=("$((_ba_v&__CRYPTO_SIG_MASK))"); _ba_carry=$((_ba_v>>26)); done
  s+=("$_ba_carry")
  __crypto_sig_bn_compare s me _ba_cmp
  if ((_ba_cmp>=0)); then
    for ((_ba_idx=0;_ba_idx<_ba_count;_ba_idx++)); do _ba_v=$((s[_ba_idx]-me[_ba_idx]-_ba_borrow)); if ((_ba_v<0)); then _ba_v=$((_ba_v+__CRYPTO_SIG_RADIX)); _ba_borrow=1; else _ba_borrow=0; fi; s[_ba_idx]=$_ba_v; done
    s[_ba_count]=$((s[_ba_count]-_ba_borrow))
  fi
  _ba_o=("${s[@]:0:_ba_count}")
}

__crypto_sig_bn_sub() { # A B MOD OUT
  local -n _bs_a=$1 _bs_b=$2 _bs_m=$3 _bs_o=$4
  local _bs_count=${#_bs_m[@]} _bs_idx _bs_v _bs_borrow=0 _bs_carry=0
  local -a d=()
  for ((_bs_idx=0;_bs_idx<_bs_count;_bs_idx++)); do _bs_v=$((_bs_a[_bs_idx]-_bs_b[_bs_idx]-_bs_borrow)); if ((_bs_v<0)); then _bs_v=$((_bs_v+__CRYPTO_SIG_RADIX)); _bs_borrow=1; else _bs_borrow=0; fi; d+=("$_bs_v"); done
  if ((_bs_borrow)); then for ((_bs_idx=0;_bs_idx<_bs_count;_bs_idx++)); do _bs_v=$((d[_bs_idx]+_bs_m[_bs_idx]+_bs_carry)); d[_bs_idx]=$((_bs_v&__CRYPTO_SIG_MASK)); _bs_carry=$((_bs_v>>26)); done; fi
  _bs_o=("${d[@]}")
}

# CIOS Montgomery multiplication; modulus must be odd and operands reduced.
__crypto_sig_mont_mul() { # A B MOD N0INV OUT
  local -n _bm_a=$1 _bm_b=$2 _bm_m=$3 _bm_o=$5
  local _bm_count=${#_bm_m[@]} _bm_n0inv=$4 _bm_i _bm_j _bm_v _bm_carry _bm_q _bm_cmp _bm_borrow=0
  local -a t=() ext=() result=()
  for ((_bm_i=0;_bm_i<_bm_count+2;_bm_i++)); do t+=(0); done
  for ((_bm_i=0;_bm_i<_bm_count;_bm_i++)); do
    _bm_carry=0
    for ((_bm_j=0;_bm_j<_bm_count;_bm_j++)); do _bm_v=$((t[_bm_j]+_bm_a[_bm_j]*_bm_b[_bm_i]+_bm_carry)); t[_bm_j]=$((_bm_v&__CRYPTO_SIG_MASK)); _bm_carry=$((_bm_v>>26)); done
    _bm_v=$((t[_bm_count]+_bm_carry)); t[_bm_count]=$((_bm_v&__CRYPTO_SIG_MASK)); t[_bm_count+1]=$((t[_bm_count+1]+(_bm_v>>26)))
    _bm_q=$(((t[0]*_bm_n0inv)&__CRYPTO_SIG_MASK)); _bm_carry=0
    _bm_v=$((t[0]+_bm_q*_bm_m[0])); _bm_carry=$((_bm_v>>26))
    for ((_bm_j=1;_bm_j<_bm_count;_bm_j++)); do _bm_v=$((t[_bm_j]+_bm_q*_bm_m[_bm_j]+_bm_carry)); t[_bm_j-1]=$((_bm_v&__CRYPTO_SIG_MASK)); _bm_carry=$((_bm_v>>26)); done
    _bm_v=$((t[_bm_count]+_bm_carry)); t[_bm_count-1]=$((_bm_v&__CRYPTO_SIG_MASK)); t[_bm_count]=$((t[_bm_count+1]+(_bm_v>>26))); t[_bm_count+1]=0
  done
  for ((_bm_i=0;_bm_i<_bm_count;_bm_i++)); do result+=("${t[_bm_i]}"); done
  ext=("${_bm_m[@]}" 0)
  local -a rext=("${result[@]}" "${t[_bm_count]}")
  __crypto_sig_bn_compare rext ext _bm_cmp
  if ((_bm_cmp>=0)); then
    for ((_bm_i=0;_bm_i<_bm_count;_bm_i++)); do _bm_v=$((result[_bm_i]-_bm_m[_bm_i]-_bm_borrow)); if ((_bm_v<0)); then _bm_v=$((_bm_v+__CRYPTO_SIG_RADIX)); _bm_borrow=1; else _bm_borrow=0; fi; result[_bm_i]=$_bm_v; done
  fi
  _bm_o=("${result[@]}")
}

__crypto_sig_mont_setup() { # MOD OUT_N0INV OUT_R OUT_R2
  local -n _bms_m=$1 _bms_n0=$2 _bms_r=$3 _bms_r2=$4
  local _bms_count=${#_bms_m[@]} i x=1 k
  for ((k=0;k<5;k++)); do x=$(((x*(2-_bms_m[0]*x))&__CRYPTO_SIG_MASK)); done
  _bms_n0=$(((__CRYPTO_SIG_RADIX-x)&__CRYPTO_SIG_MASK))
  _bms_r=(); for ((i=0;i<_bms_count;i++)); do _bms_r+=(0); done; _bms_r[0]=1
  local -a _bms_double=()
  for ((i=0;i<_bms_count*26;i++)); do __crypto_sig_bn_add _bms_r _bms_r _bms_m _bms_double; _bms_r=("${_bms_double[@]}"); done
  _bms_r2=("${_bms_r[@]}")
  for ((i=0;i<_bms_count*26;i++)); do __crypto_sig_bn_add _bms_r2 _bms_r2 _bms_m _bms_double; _bms_r2=("${_bms_double[@]}"); done
}

__crypto_sig_mod_activate() { # MODULUS
  local -n _ma_mod=$1
  __crypto_sig_mont_setup _ma_mod __CRYPTO_SIG_MOD_N0 __CRYPTO_SIG_MOD_R __CRYPTO_SIG_MOD_R2 || return 1
  __CRYPTO_SIG_MODULUS=("${_ma_mod[@]}")
  __CRYPTO_SIG_MOD_LIMBS=${#_ma_mod[@]}
  __CRYPTO_SIG_MOD_ONE=(); for ((i=0;i<__CRYPTO_SIG_MOD_LIMBS;i++)); do __CRYPTO_SIG_MOD_ONE+=(0); done; __CRYPTO_SIG_MOD_ONE[0]=1
}

__crypto_sig_mod_add_mont() { # A B OUT
  __crypto_sig_bn_add "$1" "$2" __CRYPTO_SIG_MODULUS "$3"
}

__crypto_sig_mod_sub_mont() { # A B OUT
  __crypto_sig_bn_sub "$1" "$2" __CRYPTO_SIG_MODULUS "$3"
}

__crypto_sig_mod_to_mont() { # NORMAL OUT
  __crypto_sig_mont_mul "$1" __CRYPTO_SIG_MOD_R2 __CRYPTO_SIG_MODULUS "$__CRYPTO_SIG_MOD_N0" "$2"
}

__crypto_sig_mod_from_mont() { # MONT OUT
  __crypto_sig_mont_mul "$1" __CRYPTO_SIG_MOD_ONE __CRYPTO_SIG_MODULUS "$__CRYPTO_SIG_MOD_N0" "$2"
}

__crypto_sig_mod_mul_mont() { # A B OUT
  __crypto_sig_mont_mul "$1" "$2" __CRYPTO_SIG_MODULUS "$__CRYPTO_SIG_MOD_N0" "$3"
}

__crypto_sig_int_to_bytes() { # LIMBS OUT WIDTH
  __crypto_sig_ff_to_bytes "$1" 26 "$3" "$2"
}

# __crypto_sig_limbs_eq A B   status 0 when the arrays of limbs A and B are equal.  Limbs are above
# 255, so this is not data.bytes.eq; the values are public (points and signatures being checked),
# so the comparison need not take constant time: one string comparison, lengths first.
__crypto_sig_limbs_eq() {
  local -n _le_a=$1 _le_b=$2
  local IFS=' '
  (( ${#_le_a[@]} == ${#_le_b[@]} )) && [[ "${_le_a[*]}" == "${_le_b[*]}" ]]
}

# ---------------------------------------------------------------------------
# Fast modular arithmetic (used by the ECDSA and RSA checks below)
# ---------------------------------------------------------------------------
#
# The array code above costs a few commands per limb operation, and a signature check is millions
# of those.  Here a whole field operation, or a whole point operation, is ONE arithmetic
# expression (the method of lib/crypto: see its DESIGN.md), generated for one modulus:
#
# - a number is N limbs of B bits, each limb a scalar variable PREFIX0..PREFIX<N-1>; limbs are
#   kept below 2^B except the top one, which holds whatever is left (values are never negative);
# - multiplication is Montgomery's, with R = 2^(B*N).  N is chosen so that R is well above the
#   modulus m (by SLACK bits): then results need no final subtraction.  For operands a, b with
#   a*b < R*m the result is below 2m, and values are simply left unreduced ("lazy") in between:
#   an addition adds limbs, a subtraction adds a multiple of m first to stay positive, and both
#   then carry.  The comments on the point formulas give the size of each value in units of m;
# - a product column is at most 2N-1 limb products plus a carry, which must stay below 2^63:
#   B = 29 for N <= 16 (the curves), B = 26 for N up to 1000 (RSA);
# - the modulus limbs are literals in the generated text, and zero limbs produce no terms;
# - every expression ends in ",1" (status 0 under set -e).
#
# Templates use F and G for the operands' variable prefixes and H for the result's; temporaries
# are _u, _c, _q<i>, _t<i>.  H may be one of the operands.

# __crypto_sig_ff_gen MOD N B OUT_MUL OUT_SQR [F G H]   templates for H = F*G/R and H = F*F/R mod MOD
# (MOD: limbs of B bits, lowest first, odd; missing high limbs are zero.  Any digits that add up
# to the modulus will do, negative ones too: see __crypto_sig_ec_init).  With F, G and H given,
# the text is written for those variable prefixes at once: replacing the placeholders in a
# template of an RSA modulus's size (100 KB and more) would take longer than the arithmetic.
__crypto_sig_ff_gen() {
  local -n _fg_m=$1 _fg_mul=$4 _fg_sqr=$5
  local -i _fg_n=$2 _fg_b=$3 _fg_j _fg_k _fg_x=1 _fg_mask=$(( (1 << $3) - 1 )) _fg_lo _fg_hi _fg_m0=${_fg_m[0]}
  local _fg_i _fg_s _fg_e _fg_mulx= _fg_sqrx= _fg_n0 _fg_f=${6:-F} _fg_g=${7:-G} _fg_h=${8:-H}
  local -a _fg_red=()
  # _fg_n0 = -1/m mod 2^B (Newton's iteration doubles the correct bits each round)
  for ((_fg_k = 0; _fg_k < 6; _fg_k++)); do _fg_x=$(( _fg_x * (2 - _fg_m0 * _fg_x) & _fg_mask )); done
  _fg_n0=$(( (_fg_mask + 1 - _fg_x) & _fg_mask ))
  # reduction terms of column k: q[k-j] * m[j] for j >= 1 (j = 0 goes into the carry)
  for ((_fg_k = 0; _fg_k < 2 * _fg_n - 1; _fg_k++)); do
    _fg_s=
    ((_fg_lo = _fg_k - _fg_n + 1, _fg_lo < 1 ? _fg_lo = 1 : 1, _fg_hi = _fg_k < _fg_n - 1 ? _fg_k : _fg_n - 1, 1))
    for ((_fg_j = _fg_lo; _fg_j <= _fg_hi; _fg_j++)); do
      ((${_fg_m[_fg_j]:-0})) && _fg_s+="+_q$((_fg_k - _fg_j))*${_fg_m[_fg_j]}"
    done
    _fg_red[_fg_k]=$_fg_s
  done
  for ((_fg_k = 0; _fg_k < 2 * _fg_n - 1; _fg_k++)); do
    ((_fg_lo = _fg_k - _fg_n + 1, _fg_lo < 0 ? _fg_lo = 0 : 1, _fg_hi = _fg_k < _fg_n - 1 ? _fg_k : _fg_n - 1, 1))
    # the products of column k: all of them for F*G; for F*F each pair once, doubled
    _fg_s= _fg_e=
    for ((_fg_i = _fg_lo; _fg_i <= _fg_hi; _fg_i++)); do
      _fg_j=$((_fg_k - _fg_i))
      _fg_s+="+$_fg_f$_fg_i*$_fg_g$_fg_j"
      ((_fg_i < _fg_j)) && _fg_e+="+$_fg_f$_fg_i*$_fg_f$_fg_j"
    done
    [[ -z $_fg_e ]] || _fg_e="+2*(${_fg_e#+})"
    ((_fg_k & 1)) || _fg_e+="+$_fg_f$((_fg_k / 2))*$_fg_f$((_fg_k / 2))"
    ((_fg_k)) && { _fg_s="_c$_fg_s" _fg_e="_c$_fg_e"; }
    _fg_s=${_fg_s#+}${_fg_red[_fg_k]} _fg_e=${_fg_e#+}${_fg_red[_fg_k]}
    if ((_fg_k < _fg_n)); then
      # low half: choose q so that the column becomes a multiple of 2^B, and carry it away
      _fg_i="_q$_fg_k=(_u&$_fg_mask)*$_fg_n0&$_fg_mask,_c=_u+_q$_fg_k*$_fg_m0>>$_fg_b,"
      _fg_mulx+="_u=$_fg_s,$_fg_i" _fg_sqrx+="_u=$_fg_e,$_fg_i"
    else
      _fg_i="_c=_t$((_fg_k - _fg_n))>>$_fg_b,_t$((_fg_k - _fg_n))&=$_fg_mask,"
      _fg_mulx+="_t$((_fg_k - _fg_n))=$_fg_s,$_fg_i" _fg_sqrx+="_t$((_fg_k - _fg_n))=$_fg_e,$_fg_i"
    fi
  done
  _fg_s="$_fg_h$((_fg_n - 1))=_c"
  for ((_fg_i = 0; _fg_i < _fg_n - 1; _fg_i++)); do _fg_s+=",$_fg_h$_fg_i=_t$_fg_i"; done
  _fg_mul=$_fg_mulx$_fg_s _fg_sqr=$_fg_sqrx$_fg_s
}

# __crypto_sig_ff_op VAR TEMPLATE H [F [G]]   append TEMPLATE, specialised, and a comma to VAR
__crypto_sig_ff_op() {
  local -n _fo_e=$1
  local _fo_s=${2//H/$3}
  _fo_s=${_fo_s//F/${4:-}}
  _fo_e+=${_fo_s//G/${5:-}},
}

# __crypto_sig_ff_lin VAR MOD N B H EXPR K   append  H = EXPR + K*MOD, carried.  EXPR is written for one
# limb, with # for the limb number ("_ex#-_ed#"); it must be positive as a whole number once
# K*MOD is added (single limbs may go negative on the way: the carry is a floor).
__crypto_sig_ff_lin() {
  local -n _fl_e=$1 _fl_m=$2
  local -i _fl_n=$3 _fl_b=$4 _fl_i _fl_v _fl_mask=$(( (1 << $4) - 1 ))
  local _fl_s=
  for ((_fl_i = 0; _fl_i < _fl_n; _fl_i++)); do
    _fl_v=$(( $7 * ${_fl_m[_fl_i]:-0} ))
    _fl_s+="_t$_fl_i=${6//#/$_fl_i}"
    ((_fl_v)) && _fl_s+="+$_fl_v"
    _fl_s+=,
  done
  for ((_fl_i = 0; _fl_i < _fl_n - 1; _fl_i++)); do _fl_s+="_t$((_fl_i + 1))+=_t$_fl_i>>$_fl_b,_t$_fl_i&=$_fl_mask,"; done
  for ((_fl_i = 0; _fl_i < _fl_n; _fl_i++)); do _fl_s+="$5$_fl_i=_t$_fl_i,"; done
  _fl_e+=$_fl_s
}

# __crypto_sig_ff_zt VAR MULTEMPLATE MOD N SRC ONE TMP   append  _zt = (SRC is 0 mod MOD).  SRC/R is
# computed into TMP (ONE holds the plain number 1): that is fully reduced except that it may be
# MOD itself, so it is compared with 0 and with MOD.
__crypto_sig_ff_zt() {
  local -n _fz_e=$1 _fz_m=$3
  local -i _fz_n=$4 _fz_i
  local _fz_a= _fz_b=
  __crypto_sig_ff_op "$1" "$2" "$7" "$5" "$6"
  for ((_fz_i = 0; _fz_i < _fz_n; _fz_i++)); do _fz_a+="|$7$_fz_i" _fz_b+="&&$7$_fz_i==${_fz_m[_fz_i]:-0}"; done
  _fz_e+="_zt=(${_fz_a#|})==0||(${_fz_b#&&}),"
}

# __crypto_sig_ff_from_bytes BYTES B N OUT   big-endian bytes -> N limbs of B bits; status 1 when the
# number does not fit
__crypto_sig_ff_from_bytes() {
  local -n _fb_in=$1 _fb_out=$4
  local -i _fb_b=$2 _fb_n=$3 _fb_i _fb_j=0 _fb_acc=0 _fb_bits=0 _fb_mask=$(( (1 << $2) - 1 ))
  local -a _fb_r=()
  for ((_fb_i = ${#_fb_in[@]} - 1; _fb_i >= 0; _fb_i--)); do
    ((_fb_acc |= _fb_in[_fb_i] << _fb_bits, _fb_bits += 8,
      _fb_bits >= _fb_b ? (_fb_r[_fb_j++] = _fb_acc & _fb_mask, _fb_acc >>= _fb_b, _fb_bits -= _fb_b) : 1, 1))
  done
  _fb_r[_fb_j++]=$_fb_acc
  for ((; _fb_j < _fb_n; _fb_j++)); do _fb_r[_fb_j]=0; done
  for ((_fb_i = _fb_n; _fb_i < _fb_j; _fb_i++)); do ((_fb_r[_fb_i] == 0)) || return 1; done
  _fb_out=("${_fb_r[@]:0:_fb_n}")
}

# __crypto_sig_ff_to_bytes LIMBS B WIDTH OUT   limbs (each below 2^B) -> WIDTH big-endian bytes
__crypto_sig_ff_to_bytes() {
  local -n _tb_in=$1 _tb_out=$4
  local -i _tb_b=$2 _tb_i _tb_j=0 _tb_acc=0 _tb_bits=0 _tb_cnt=${#_tb_in[@]}
  local -a _tb_r=()
  for ((_tb_i = $3 - 1; _tb_i >= 0; _tb_i--)); do
    ((_tb_bits < 8 && _tb_j < _tb_cnt ? (_tb_acc |= _tb_in[_tb_j++] << _tb_bits, _tb_bits += _tb_b) : 1,
      _tb_r[_tb_i] = _tb_acc & 255, _tb_acc >>= 8, _tb_bits -= 8, 1))
  done
  _tb_out=("${_tb_r[@]}")
}

# __crypto_sig_ff_load PREFIX ARRAY N / __crypto_sig_ff_store PREFIX N ARRAY   limbs between an array and the
# caller's scalar variables PREFIX0..
__crypto_sig_ff_load() {
  local -n _ld_a=$2
  local -i _ld_i
  for ((_ld_i = 0; _ld_i < $3; _ld_i++)); do printf -v "$1$_ld_i" %d "${_ld_a[_ld_i]:-0}"; done
}

__crypto_sig_ff_store() {
  local -n _st_a=$3
  local -i _st_i
  local _st_v
  _st_a=()
  for ((_st_i = 0; _st_i < $2; _st_i++)); do _st_v=$1$_st_i; _st_a+=("${!_st_v}"); done
}

# __crypto_sig_ff_cmp A B   limb arrays of the same length, fully carried: status 0 when A < B
__crypto_sig_ff_less() {
  local -n _fc_a=$1 _fc_b=$2
  local -i _fc_i
  for ((_fc_i = ${#_fc_a[@]} - 1; _fc_i >= 0; _fc_i--)); do
    ((_fc_a[_fc_i] < _fc_b[_fc_i])) && return 0
    ((_fc_a[_fc_i] > _fc_b[_fc_i])) && return 1
  done
  return 1
}

# __crypto_sig_ff_r2 MOD N B SQR_EXPR MUL_EXPR ACC BASE OUT_RM
# Leaves R^2 mod MOD (lazy) in the caller's scalars ACC0.., and R mod MOD (reduced) in the array
# OUT_RM.  SQR_EXPR and MUL_EXPR are the names of variables holding the expressions
# "ACC = ACC^2" and "ACC = ACC*BASE" for this modulus.
#   R mod m: 2^L - m for L the bit length of m, doubled mod m up to 2^(B*N);
#   R^2 mod m: (2R)^(B*N) by Montgomery square-and-multiply, as (2R)^k stands for 2^k.
__crypto_sig_ff_r2() {
  local -n _r2_m=$1 _r2_rm=$8
  local -i _r2_n=$2 _r2_b=$3 _r2_i _r2_k _r2_l=0 _r2_v _r2_c _r2_mask=$(( (1 << $3) - 1 )) _r2_e=$(( $2 * $3 ))
  local -a _r2_x=() _r2_mm=()
  local _r2_sq=${!4}1 _r2_mul=${!5}1
  for ((_r2_i = 0; _r2_i < _r2_n; _r2_i++)); do _r2_mm[_r2_i]=${_r2_m[_r2_i]:-0}; done
  for ((_r2_i = _r2_n - 1; _r2_i >= 0; _r2_i--)); do
    if ((_r2_mm[_r2_i])); then
      _r2_v=${_r2_mm[_r2_i]}; _r2_l=$((_r2_i * _r2_b))
      while ((_r2_v)); do ((_r2_l++, _r2_v >>= 1, 1)); done
      break
    fi
  done
  ((_r2_l > 1 && _r2_l + 2 <= _r2_e)) || return 1
  # x = 2^L - m
  _r2_c=0
  for ((_r2_i = 0; _r2_i < _r2_n; _r2_i++)); do
    ((_r2_v = (_r2_i == _r2_l / _r2_b ? 1 << _r2_l % _r2_b : 0) - _r2_mm[_r2_i] - _r2_c,
      _r2_c = _r2_v < 0, _r2_x[_r2_i] = _r2_v & _r2_mask, 1))
  done
  # double mod m: L+1 .. B*N for R, and once more for 2R
  for ((_r2_k = _r2_l; _r2_k <= _r2_e; _r2_k++)); do
    ((_r2_k == _r2_e)) && _r2_rm=("${_r2_x[@]}")
    _r2_c=0
    for ((_r2_i = 0; _r2_i < _r2_n; _r2_i++)); do
      ((_r2_v = _r2_x[_r2_i] << 1 | _r2_c, _r2_c = _r2_v >> _r2_b, _r2_x[_r2_i] = _r2_v & _r2_mask, 1))
    done
    if ! __crypto_sig_ff_less _r2_x _r2_mm; then
      _r2_c=0
      for ((_r2_i = 0; _r2_i < _r2_n; _r2_i++)); do
        ((_r2_v = _r2_x[_r2_i] - _r2_mm[_r2_i] - _r2_c, _r2_c = _r2_v < 0, _r2_x[_r2_i] = _r2_v & _r2_mask, 1))
      done
    fi
  done
  __crypto_sig_ff_load "$6" _r2_x "$_r2_n"; __crypto_sig_ff_load "$7" _r2_x "$_r2_n"
  for ((_r2_k = 0; _r2_e >> _r2_k > 1; _r2_k++)); do :; done      # _r2_k = index of the top bit of B*N
  for ((_r2_k--; _r2_k >= 0; _r2_k--)); do
    ((_r2_sq, 1))
    ((_r2_e >> _r2_k & 1)) && ((_r2_mul, 1))
  done
  return 0
}

# ---------------------------------------------------------------------------
# RSA public operation with the fast arithmetic: limbs of 26 bits (the array format of this file)
# ---------------------------------------------------------------------------

__crypto_sig_bn_pow_public() { # BASE EXP_BYTES MOD OUT_BYTES   (BASE, MOD: 26-bit limbs; MOD odd)
  local -n _bp_base=$1 _bp_exp=$2 _bp_mod=$3 _bp_out=$4
  local -i _bp_count=${#_bp_mod[@]} _bp_n _bp_i _bp_bit _bp_l=0 _bp_v _bp_on=0
  local _bp_cmp _bp_sq _bp_ml
  local -a _bp_rm=() _bp_res=() _bp_one=(1) _bp_vars=() _bp_m=()
  ((_bp_count > 0 && (_bp_mod[0] & 1) == 1)) || return 1
  __crypto_sig_bn_compare _bp_base _bp_mod _bp_cmp; ((_bp_cmp < 0)) || return 1
  for ((_bp_i = _bp_count - 1; _bp_i >= 0; _bp_i--)); do
    if ((_bp_mod[_bp_i])); then
      _bp_v=${_bp_mod[_bp_i]}; _bp_l=$((_bp_i * 26))
      while ((_bp_v)); do ((_bp_l++, _bp_v >>= 1, 1)); done
      break
    fi
  done
  ((_bp_l > 1)) || return 1
  _bp_n=$(( (_bp_l + 2 + 25) / 26 ))              # R = 2^(26 n) is at least 4 times the modulus
  for ((_bp_i = 0; _bp_i < _bp_n; _bp_i++)); do
    _bp_m[_bp_i]=${_bp_mod[_bp_i]:-0}
    _bp_vars+=("_ra$_bp_i" "_rb$_bp_i" "_t$_bp_i" "_q$_bp_i")
  done
  local "${_bp_vars[@]}" _u _c
  # the two expressions: _ra = _ra^2 and _ra = _ra * _rb
  __crypto_sig_ff_gen _bp_m "$_bp_n" 26 _bp_ml _bp_sq _ra _rb _ra
  _bp_ml+=, _bp_sq+=,
  # _ra = R^2; then BASE into Montgomery form (BASE * R^2), kept in _rb
  __crypto_sig_ff_r2 _bp_m "$_bp_n" 26 _bp_sq _bp_ml _ra _rb _bp_rm || return 1
  _bp_sq+=1 _bp_ml+=1
  __crypto_sig_ff_load _rb _bp_base "$_bp_n"; ((_bp_ml))
  __crypto_sig_ff_store _ra "$_bp_n" _bp_res; __crypto_sig_ff_load _rb _bp_res "$_bp_n"
  # square and multiply from the top bit of the exponent; the result is 1 (that is R) for exponent 0
  __crypto_sig_ff_load _ra _bp_rm "$_bp_n"
  for ((_bp_i = 0; _bp_i < ${#_bp_exp[@]}; _bp_i++)); do
    for ((_bp_bit = 7; _bp_bit >= 0; _bp_bit--)); do
      ((_bp_on)) && ((_bp_sq))
      if ((_bp_exp[_bp_i] >> _bp_bit & 1)); then ((_bp_ml)); _bp_on=1; fi
    done
  done
  # out of Montgomery form: a result in [0, m], where m itself stands for 0
  __crypto_sig_ff_load _rb _bp_one "$_bp_n"; ((_bp_ml))
  __crypto_sig_ff_store _ra "$_bp_n" _bp_res
  if [[ "${_bp_res[*]}" == "${_bp_m[*]}" ]]; then
    for ((_bp_i = 0; _bp_i < _bp_n; _bp_i++)); do _bp_res[_bp_i]=0; done
  fi
  __crypto_sig_ff_to_bytes _bp_res 26 "$(( (_bp_count * 26 + 7) / 8 ))" _bp_out
}

__crypto_sig_rsa_public_op() { # N E SIGNATURE_BYTES OUT_BYTES
  local -n _rpo_n=$1 _rpo_e=$2 _rpo_sig=$3 _rpo_out=$4
  local limbs=${#_rpo_n[@]}
  local -a n=("${_rpo_n[@]}") e=("${_rpo_e[@]}") sig=("${_rpo_sig[@]}") base=() result=()
  __crypto_sig_bn_from_bytes sig base "$limbs" || return 1
  __crypto_sig_bn_pow_public base e n result || return 1
  local top=${_rpo_n[${#_rpo_n[@]}-1]} bits=0 i width
  while ((top)); do bits=$((bits+1)); top=$((top>>1)); done
  width=$(( ((${#_rpo_n[@]}-1)*26+bits+7)/8 ))
  while ((${#result[@]}>width)); do result=("${result[@]:1}"); done
  while ((${#result[@]}<width)); do result=(0 "${result[@]}"); done
  _rpo_out=("${result[@]}")
}

# ---------------------------------------------------------------------------
# bash 3.2 to 4.2 have no namerefs: the functions above that take arrays by name with "local -n"
# are defined again here, copying the arrays with eval (as the former bash 3.2 default did).
# Everything else in this file is shared by every bash.
# ---------------------------------------------------------------------------
# (imported in a command of its own: an alias expands only in code read after it)
if shlibs.bashbefore 4 3; then
shlibs.import crypto.util
fi
if shlibs.bashbefore 4 3; then

__crypto_sig_bn_compare() { # A B OUT
  eval "local -a _bc_a=(\"\${$1[@]}\")"
  eval "local -a _bc_b=(\"\${$2[@]}\")"
  eval "local _bc_out=\${$3}"
  local _bc_idx _bc_cmp=0
  for ((_bc_idx=${#_bc_a[@]}-1;_bc_idx>=0;_bc_idx--)); do
    if ((_bc_a[_bc_idx] > _bc_b[_bc_idx])); then _bc_cmp=1; break; fi
    if ((_bc_a[_bc_idx] < _bc_b[_bc_idx])); then _bc_cmp=-1; break; fi
  done
  _bc_out=$_bc_cmp
  local __sig_rc=$?
  eval "$1=(\"\${_bc_a[@]}\")"
  eval "$2=(\"\${_bc_b[@]}\")"
  eval "$3=\${_bc_out}"
  return $__sig_rc
}

__crypto_sig_bn_is_zero() { # A
  eval "local -a _bz_a=(\"\${$1[@]}\")"
  local _bz_v
  for _bz_v in "${_bz_a[@]}"; do ((_bz_v==0)) || return 1; done
  eval "$1=(\"\${_bz_a[@]}\")"
  return 0
  local __sig_rc=$?
  eval "$1=(\"\${_bz_a[@]}\")"
  return $__sig_rc
}

__crypto_sig_bn_is_one() { # A
  eval "local -a _bo_a=(\"\${$1[@]}\")"
  local _bo_i
  ((${#_bo_a[@]}>0 && _bo_a[0]==1)) || return 1
  for ((_bo_i=1;_bo_i<${#_bo_a[@]};_bo_i++)); do ((_bo_a[_bo_i]==0)) || return 1; done
  local __sig_rc=$?
  eval "$1=(\"\${_bo_a[@]}\")"
  return $__sig_rc
}

__crypto_sig_bn_shift_right_one() { # IN OUT
  eval "local -a _sr_in=(\"\${$1[@]}\")"
  eval "local -a _sr_out=(\"\${$2[@]}\")"
  local _sr_i _sr_carry=0 _sr_next
  _sr_out=()
  for ((_sr_i=${#_sr_in[@]}-1;_sr_i>=0;_sr_i--)); do
    _sr_next=$((_sr_in[_sr_i]&1))
    _sr_out[_sr_i]=$(((_sr_in[_sr_i]>>1)|(_sr_carry<<25)))
    _sr_carry=$_sr_next
  done
  local __sig_rc=$?
  eval "$1=(\"\${_sr_in[@]}\")"
  eval "$2=(\"\${_sr_out[@]}\")"
  return $__sig_rc
}

# Binary extended-GCD inverse. This avoids hundreds of Montgomery
# multiplications for exponentiation by modulus-2 in the ECDSA hot path.
__crypto_sig_bn_mod_inverse_binary() { # A MODULUS OUT
  eval "local -a _bi_a=(\"\${$1[@]}\")"
  eval "local -a _bi_mod=(\"\${$2[@]}\")"
  eval "local -a _bi_out=(\"\${$3[@]}\")"
  local _bi_cmp _bi_i _bi_val _bi_carry
  local -a _bi_u=("${_bi_a[@]}") _bi_v=("${_bi_mod[@]}") _bi_x1=() _bi_x2=() _bi_tmp=() _bi_sum=()
  _bi_x1=(1); for ((_bi_i=1;_bi_i<${#_bi_mod[@]};_bi_i++)); do _bi_x1+=(0); done
  _bi_x2=(); for ((_bi_i=0;_bi_i<${#_bi_mod[@]};_bi_i++)); do _bi_x2+=(0); done
  __crypto_sig_bn_is_zero _bi_u && return 1
  while ! __crypto_sig_bn_is_one _bi_u && ! __crypto_sig_bn_is_one _bi_v; do
    __crypto_sig_bn_is_zero _bi_u && return 1
    while (((_bi_u[0]&1)==0)); do
      __crypto_sig_bn_shift_right_one _bi_u _bi_tmp; _bi_u=("${_bi_tmp[@]}")
      if (((_bi_x1[0]&1)==0)); then
        __crypto_sig_bn_shift_right_one _bi_x1 _bi_tmp; _bi_x1=("${_bi_tmp[@]}")
      else
        _bi_sum=(); _bi_carry=0
        for ((_bi_i=0;_bi_i<${#_bi_mod[@]};_bi_i++)); do
          _bi_val=$((_bi_x1[_bi_i]+_bi_mod[_bi_i]+_bi_carry)); _bi_sum+=($((_bi_val&__CRYPTO_SIG_MASK))); _bi_carry=$((_bi_val>>26))
        done
        _bi_sum+=($_bi_carry); _bi_carry=0
        for ((_bi_i=${#_bi_sum[@]}-1;_bi_i>=0;_bi_i--)); do
          _bi_val=${_bi_sum[_bi_i]}; _bi_sum[_bi_i]=$(((_bi_val>>1)|(_bi_carry<<25))); _bi_carry=$((_bi_val&1))
        done
        _bi_x1=("${_bi_sum[@]:0:${#_bi_mod[@]}}")
      fi
    done
    while (((_bi_v[0]&1)==0)); do
      __crypto_sig_bn_shift_right_one _bi_v _bi_tmp; _bi_v=("${_bi_tmp[@]}")
      if (((_bi_x2[0]&1)==0)); then
        __crypto_sig_bn_shift_right_one _bi_x2 _bi_tmp; _bi_x2=("${_bi_tmp[@]}")
      else
        _bi_sum=(); _bi_carry=0
        for ((_bi_i=0;_bi_i<${#_bi_mod[@]};_bi_i++)); do
          _bi_val=$((_bi_x2[_bi_i]+_bi_mod[_bi_i]+_bi_carry)); _bi_sum+=($((_bi_val&__CRYPTO_SIG_MASK))); _bi_carry=$((_bi_val>>26))
        done
        _bi_sum+=($_bi_carry); _bi_carry=0
        for ((_bi_i=${#_bi_sum[@]}-1;_bi_i>=0;_bi_i--)); do
          _bi_val=${_bi_sum[_bi_i]}; _bi_sum[_bi_i]=$(((_bi_val>>1)|(_bi_carry<<25))); _bi_carry=$((_bi_val&1))
        done
        _bi_x2=("${_bi_sum[@]:0:${#_bi_mod[@]}}")
      fi
    done
    __crypto_sig_bn_compare _bi_u _bi_v _bi_cmp
    if ((_bi_cmp>=0)); then
      __crypto_sig_bn_sub _bi_u _bi_v _bi_mod _bi_tmp; _bi_u=("${_bi_tmp[@]}")
      __crypto_sig_bn_sub _bi_x1 _bi_x2 _bi_mod _bi_tmp; _bi_x1=("${_bi_tmp[@]}")
    else
      __crypto_sig_bn_sub _bi_v _bi_u _bi_mod _bi_tmp; _bi_v=("${_bi_tmp[@]}")
      __crypto_sig_bn_sub _bi_x2 _bi_x1 _bi_mod _bi_tmp; _bi_x2=("${_bi_tmp[@]}")
    fi
  done
  if __crypto_sig_bn_is_one _bi_u; then _bi_out=("${_bi_x1[@]}")
  elif __crypto_sig_bn_is_one _bi_v; then _bi_out=("${_bi_x2[@]}")
  else return 1
  fi
  local __sig_rc=$?
  eval "$1=(\"\${_bi_a[@]}\")"
  eval "$2=(\"\${_bi_mod[@]}\")"
  eval "$3=(\"\${_bi_out[@]}\")"
  return $__sig_rc
}

__crypto_sig_bn_add() { # A B MOD OUT
  eval "local -a _ba_a=(\"\${$1[@]}\")"
  eval "local -a _ba_b=(\"\${$2[@]}\")"
  eval "local -a _ba_m=(\"\${$3[@]}\")"
  eval "local -a _ba_o=(\"\${$4[@]}\")"
  local _ba_count=${#_ba_m[@]} _ba_idx _ba_v _ba_carry=0 _ba_borrow=0 _ba_cmp
  local -a s=() me=("${_ba_m[@]}" 0)
  for ((_ba_idx=0;_ba_idx<_ba_count;_ba_idx++)); do _ba_v=$((_ba_a[_ba_idx]+_ba_b[_ba_idx]+_ba_carry)); s+=("$((_ba_v&__CRYPTO_SIG_MASK))"); _ba_carry=$((_ba_v>>26)); done
  s+=("$_ba_carry")
  __crypto_sig_bn_compare s me _ba_cmp
  if ((_ba_cmp>=0)); then
    for ((_ba_idx=0;_ba_idx<_ba_count;_ba_idx++)); do _ba_v=$((s[_ba_idx]-me[_ba_idx]-_ba_borrow)); if ((_ba_v<0)); then _ba_v=$((_ba_v+__CRYPTO_SIG_RADIX)); _ba_borrow=1; else _ba_borrow=0; fi; s[_ba_idx]=$_ba_v; done
    s[_ba_count]=$((s[_ba_count]-_ba_borrow))
  fi
  _ba_o=("${s[@]:0:_ba_count}")
  local __sig_rc=$?
  eval "$1=(\"\${_ba_a[@]}\")"
  eval "$2=(\"\${_ba_b[@]}\")"
  eval "$3=(\"\${_ba_m[@]}\")"
  eval "$4=(\"\${_ba_o[@]}\")"
  return $__sig_rc
}

__crypto_sig_bn_sub() { # A B MOD OUT
  eval "local -a _bs_a=(\"\${$1[@]}\")"
  eval "local -a _bs_b=(\"\${$2[@]}\")"
  eval "local -a _bs_m=(\"\${$3[@]}\")"
  eval "local -a _bs_o=(\"\${$4[@]}\")"
  local _bs_count=${#_bs_m[@]} _bs_idx _bs_v _bs_borrow=0 _bs_carry=0
  local -a d=()
  for ((_bs_idx=0;_bs_idx<_bs_count;_bs_idx++)); do _bs_v=$((_bs_a[_bs_idx]-_bs_b[_bs_idx]-_bs_borrow)); if ((_bs_v<0)); then _bs_v=$((_bs_v+__CRYPTO_SIG_RADIX)); _bs_borrow=1; else _bs_borrow=0; fi; d+=("$_bs_v"); done
  if ((_bs_borrow)); then for ((_bs_idx=0;_bs_idx<_bs_count;_bs_idx++)); do _bs_v=$((d[_bs_idx]+_bs_m[_bs_idx]+_bs_carry)); d[_bs_idx]=$((_bs_v&__CRYPTO_SIG_MASK)); _bs_carry=$((_bs_v>>26)); done; fi
  _bs_o=("${d[@]}")
  local __sig_rc=$?
  eval "$1=(\"\${_bs_a[@]}\")"
  eval "$2=(\"\${_bs_b[@]}\")"
  eval "$3=(\"\${_bs_m[@]}\")"
  eval "$4=(\"\${_bs_o[@]}\")"
  return $__sig_rc
}

# CIOS Montgomery multiplication; modulus must be odd and operands reduced.
__crypto_sig_mont_mul() { # A B MOD N0INV OUT
  eval "local -a _bm_a=(\"\${$1[@]}\")"
  eval "local -a _bm_b=(\"\${$2[@]}\")"
  eval "local -a _bm_m=(\"\${$3[@]}\")"
  eval "local -a _bm_o=(\"\${$5[@]}\")"
  local _bm_count=${#_bm_m[@]} _bm_n0inv=$4 _bm_i _bm_j _bm_v _bm_carry _bm_q _bm_cmp _bm_borrow=0
  local -a t=() ext=() result=()
  for ((_bm_i=0;_bm_i<_bm_count+2;_bm_i++)); do t+=(0); done
  for ((_bm_i=0;_bm_i<_bm_count;_bm_i++)); do
    _bm_carry=0
    for ((_bm_j=0;_bm_j<_bm_count;_bm_j++)); do _bm_v=$((t[_bm_j]+_bm_a[_bm_j]*_bm_b[_bm_i]+_bm_carry)); t[_bm_j]=$((_bm_v&__CRYPTO_SIG_MASK)); _bm_carry=$((_bm_v>>26)); done
    _bm_v=$((t[_bm_count]+_bm_carry)); t[_bm_count]=$((_bm_v&__CRYPTO_SIG_MASK)); t[_bm_count+1]=$((t[_bm_count+1]+(_bm_v>>26)))
    _bm_q=$(((t[0]*_bm_n0inv)&__CRYPTO_SIG_MASK)); _bm_carry=0
    _bm_v=$((t[0]+_bm_q*_bm_m[0])); _bm_carry=$((_bm_v>>26))
    for ((_bm_j=1;_bm_j<_bm_count;_bm_j++)); do _bm_v=$((t[_bm_j]+_bm_q*_bm_m[_bm_j]+_bm_carry)); t[_bm_j-1]=$((_bm_v&__CRYPTO_SIG_MASK)); _bm_carry=$((_bm_v>>26)); done
    _bm_v=$((t[_bm_count]+_bm_carry)); t[_bm_count-1]=$((_bm_v&__CRYPTO_SIG_MASK)); t[_bm_count]=$((t[_bm_count+1]+(_bm_v>>26))); t[_bm_count+1]=0
  done
  for ((_bm_i=0;_bm_i<_bm_count;_bm_i++)); do result+=("${t[_bm_i]}"); done
  ext=("${_bm_m[@]}" 0)
  local -a rext=("${result[@]}" "${t[_bm_count]}")
  __crypto_sig_bn_compare rext ext _bm_cmp
  if ((_bm_cmp>=0)); then
    for ((_bm_i=0;_bm_i<_bm_count;_bm_i++)); do _bm_v=$((result[_bm_i]-_bm_m[_bm_i]-_bm_borrow)); if ((_bm_v<0)); then _bm_v=$((_bm_v+__CRYPTO_SIG_RADIX)); _bm_borrow=1; else _bm_borrow=0; fi; result[_bm_i]=$_bm_v; done
  fi
  _bm_o=("${result[@]}")
  local __sig_rc=$?
  eval "$1=(\"\${_bm_a[@]}\")"
  eval "$2=(\"\${_bm_b[@]}\")"
  eval "$3=(\"\${_bm_m[@]}\")"
  eval "$5=(\"\${_bm_o[@]}\")"
  return $__sig_rc
}

__crypto_sig_mont_setup() { # MOD OUT_N0INV OUT_R OUT_R2
  eval "local -a _bms_m=(\"\${$1[@]}\")"
  eval "local _bms_n0=\${$2}"
  eval "local -a _bms_r=(\"\${$3[@]}\")"
  eval "local -a _bms_r2=(\"\${$4[@]}\")"
  local _bms_count=${#_bms_m[@]} i x=1 k
  for ((k=0;k<5;k++)); do x=$(((x*(2-_bms_m[0]*x))&__CRYPTO_SIG_MASK)); done
  _bms_n0=$(((__CRYPTO_SIG_RADIX-x)&__CRYPTO_SIG_MASK))
  _bms_r=(); for ((i=0;i<_bms_count;i++)); do _bms_r+=(0); done; _bms_r[0]=1
  local -a _bms_double=()
  for ((i=0;i<_bms_count*26;i++)); do __crypto_sig_bn_add _bms_r _bms_r _bms_m _bms_double; _bms_r=("${_bms_double[@]}"); done
  _bms_r2=("${_bms_r[@]}")
  for ((i=0;i<_bms_count*26;i++)); do __crypto_sig_bn_add _bms_r2 _bms_r2 _bms_m _bms_double; _bms_r2=("${_bms_double[@]}"); done
  local __sig_rc=$?
  eval "$1=(\"\${_bms_m[@]}\")"
  eval "$2=\${_bms_n0}"
  eval "$3=(\"\${_bms_r[@]}\")"
  eval "$4=(\"\${_bms_r2[@]}\")"
  return $__sig_rc
}

__crypto_sig_mod_activate() { # MODULUS
  eval "local -a _ma_mod=(\"\${$1[@]}\")"
  __crypto_sig_mont_setup _ma_mod __CRYPTO_SIG_MOD_N0 __CRYPTO_SIG_MOD_R __CRYPTO_SIG_MOD_R2 || return 1
  __CRYPTO_SIG_MODULUS=("${_ma_mod[@]}")
  __CRYPTO_SIG_MOD_LIMBS=${#_ma_mod[@]}
  __CRYPTO_SIG_MOD_ONE=(); for ((i=0;i<__CRYPTO_SIG_MOD_LIMBS;i++)); do __CRYPTO_SIG_MOD_ONE+=(0); done; __CRYPTO_SIG_MOD_ONE[0]=1
  local __sig_rc=$?
  eval "$1=(\"\${_ma_mod[@]}\")"
  return $__sig_rc
}

# __crypto_sig_limbs_eq A B   status 0 when the arrays of limbs A and B are equal.  Limbs are above
# 255, so this is not data.bytes.eq; the values are public (points and signatures being checked),
# so the comparison need not take constant time: one string comparison, lengths first.
__crypto_sig_limbs_eq() {
  eval "local -a _le_a=(\"\${$1[@]}\")"
  eval "local -a _le_b=(\"\${$2[@]}\")"
  local IFS=' '
  (( ${#_le_a[@]} == ${#_le_b[@]} )) && [[ "${_le_a[*]}" == "${_le_b[*]}" ]]
  local __sig_rc=$?
  eval "$1=(\"\${_le_a[@]}\")"
  eval "$2=(\"\${_le_b[@]}\")"
  return $__sig_rc
}

# __crypto_sig_ff_gen MOD N B OUT_MUL OUT_SQR [F G H]   templates for H = F*G/R and H = F*F/R mod MOD
# (MOD: limbs of B bits, lowest first, odd; missing high limbs are zero.  Any digits that add up
# to the modulus will do, negative ones too: see __crypto_sig_ec_init).  With F, G and H given,
# the text is written for those variable prefixes at once: replacing the placeholders in a
# template of an RSA modulus's size (100 KB and more) would take longer than the arithmetic.
__crypto_sig_ff_gen() {
  eval "local -a _fg_m=(\"\${$1[@]}\")"
  eval "local _fg_mul=\${$4}"
  eval "local _fg_sqr=\${$5}"
  local -i _fg_n=$2 _fg_b=$3 _fg_j _fg_k _fg_x=1 _fg_mask=$(( (1 << $3) - 1 )) _fg_lo _fg_hi _fg_m0=${_fg_m[0]}
  local _fg_i _fg_s _fg_e _fg_mulx= _fg_sqrx= _fg_n0 _fg_f=${6:-F} _fg_g=${7:-G} _fg_h=${8:-H}
  local -a _fg_red=()
  # _fg_n0 = -1/m mod 2^B (Newton's iteration doubles the correct bits each round)
  for ((_fg_k = 0; _fg_k < 6; _fg_k++)); do _fg_x=$(( _fg_x * (2 - _fg_m0 * _fg_x) & _fg_mask )); done
  _fg_n0=$(( (_fg_mask + 1 - _fg_x) & _fg_mask ))
  # reduction terms of column k: q[k-j] * m[j] for j >= 1 (j = 0 goes into the carry)
  for ((_fg_k = 0; _fg_k < 2 * _fg_n - 1; _fg_k++)); do
    _fg_s=
    ((_fg_lo = _fg_k - _fg_n + 1, _fg_lo < 1 ? _fg_lo = 1 : 1, _fg_hi = _fg_k < _fg_n - 1 ? _fg_k : _fg_n - 1, 1))
    for ((_fg_j = _fg_lo; _fg_j <= _fg_hi; _fg_j++)); do
      ((${_fg_m[_fg_j]:-0})) && _fg_s+="+_q$((_fg_k - _fg_j))*${_fg_m[_fg_j]}"
    done
    _fg_red[_fg_k]=$_fg_s
  done
  for ((_fg_k = 0; _fg_k < 2 * _fg_n - 1; _fg_k++)); do
    ((_fg_lo = _fg_k - _fg_n + 1, _fg_lo < 0 ? _fg_lo = 0 : 1, _fg_hi = _fg_k < _fg_n - 1 ? _fg_k : _fg_n - 1, 1))
    # the products of column k: all of them for F*G; for F*F each pair once, doubled
    _fg_s= _fg_e=
    for ((_fg_i = _fg_lo; _fg_i <= _fg_hi; _fg_i++)); do
      _fg_j=$((_fg_k - _fg_i))
      _fg_s+="+$_fg_f$_fg_i*$_fg_g$_fg_j"
      ((_fg_i < _fg_j)) && _fg_e+="+$_fg_f$_fg_i*$_fg_f$_fg_j"
    done
    [[ -z $_fg_e ]] || _fg_e="+2*(${_fg_e#+})"
    ((_fg_k & 1)) || _fg_e+="+$_fg_f$((_fg_k / 2))*$_fg_f$((_fg_k / 2))"
    ((_fg_k)) && { _fg_s="_c$_fg_s" _fg_e="_c$_fg_e"; }
    _fg_s=${_fg_s#+}${_fg_red[_fg_k]} _fg_e=${_fg_e#+}${_fg_red[_fg_k]}
    if ((_fg_k < _fg_n)); then
      # low half: choose q so that the column becomes a multiple of 2^B, and carry it away
      _fg_i="_q$_fg_k=(_u&$_fg_mask)*$_fg_n0&$_fg_mask,_c=_u+_q$_fg_k*$_fg_m0>>$_fg_b,"
      _fg_mulx+="_u=$_fg_s,$_fg_i" _fg_sqrx+="_u=$_fg_e,$_fg_i"
    else
      _fg_i="_c=_t$((_fg_k - _fg_n))>>$_fg_b,_t$((_fg_k - _fg_n))&=$_fg_mask,"
      _fg_mulx+="_t$((_fg_k - _fg_n))=$_fg_s,$_fg_i" _fg_sqrx+="_t$((_fg_k - _fg_n))=$_fg_e,$_fg_i"
    fi
  done
  _fg_s="$_fg_h$((_fg_n - 1))=_c"
  for ((_fg_i = 0; _fg_i < _fg_n - 1; _fg_i++)); do _fg_s+=",$_fg_h$_fg_i=_t$_fg_i"; done
  _fg_mul=$_fg_mulx$_fg_s _fg_sqr=$_fg_sqrx$_fg_s
  local __sig_rc=$?
  eval "$1=(\"\${_fg_m[@]}\")"
  eval "$4=\${_fg_mul}"
  eval "$5=\${_fg_sqr}"
  return $__sig_rc
}

# __crypto_sig_ff_op VAR TEMPLATE H [F [G]]   append TEMPLATE, specialised, and a comma to VAR
__crypto_sig_ff_op() {
  eval "local _fo_e=\${$1}"
  local _fo_s=${2//H/$3}
  _fo_s=${_fo_s//F/${4:-}}
  _fo_e+=${_fo_s//G/${5:-}},
  local __sig_rc=$?
  eval "$1=\${_fo_e}"
  return $__sig_rc
}

# __crypto_sig_ff_lin VAR MOD N B H EXPR K   append  H = EXPR + K*MOD, carried.  EXPR is written for one
# limb, with # for the limb number ("_ex#-_ed#"); it must be positive as a whole number once
# K*MOD is added (single limbs may go negative on the way: the carry is a floor).
__crypto_sig_ff_lin() {
  eval "local _fl_e=\${$1}"
  eval "local -a _fl_m=(\"\${$2[@]}\")"
  local -i _fl_n=$3 _fl_b=$4 _fl_i _fl_v _fl_mask=$(( (1 << $4) - 1 ))
  local _fl_s=
  for ((_fl_i = 0; _fl_i < _fl_n; _fl_i++)); do
    _fl_v=$(( $7 * ${_fl_m[_fl_i]:-0} ))
    _fl_s+="_t$_fl_i=${6//#/$_fl_i}"
    ((_fl_v)) && _fl_s+="+$_fl_v"
    _fl_s+=,
  done
  for ((_fl_i = 0; _fl_i < _fl_n - 1; _fl_i++)); do _fl_s+="_t$((_fl_i + 1))+=_t$_fl_i>>$_fl_b,_t$_fl_i&=$_fl_mask,"; done
  for ((_fl_i = 0; _fl_i < _fl_n; _fl_i++)); do _fl_s+="$5$_fl_i=_t$_fl_i,"; done
  _fl_e+=$_fl_s
  local __sig_rc=$?
  eval "$1=\${_fl_e}"
  eval "$2=(\"\${_fl_m[@]}\")"
  return $__sig_rc
}

# __crypto_sig_ff_zt VAR MULTEMPLATE MOD N SRC ONE TMP   append  _zt = (SRC is 0 mod MOD).  SRC/R is
# computed into TMP (ONE holds the plain number 1): that is fully reduced except that it may be
# MOD itself, so it is compared with 0 and with MOD.
__crypto_sig_ff_zt() {
  eval "local _fz_e=\${$1}"
  eval "local -a _fz_m=(\"\${$3[@]}\")"
  local -i _fz_n=$4 _fz_i
  local _fz_a= _fz_b=
  __crypto_sig_ff_op "$1" "$2" "$7" "$5" "$6"
  eval "_fz_e=\${$1}"
  for ((_fz_i = 0; _fz_i < _fz_n; _fz_i++)); do _fz_a+="|$7$_fz_i" _fz_b+="&&$7$_fz_i==${_fz_m[_fz_i]:-0}"; done
  _fz_e+="_zt=(${_fz_a#|})==0||(${_fz_b#&&}),"
  local __sig_rc=$?
  eval "$1=\${_fz_e}"
  eval "$3=(\"\${_fz_m[@]}\")"
  return $__sig_rc
}

# __crypto_sig_ff_from_bytes BYTES B N OUT   big-endian bytes -> N limbs of B bits; status 1 when the
# number does not fit
__crypto_sig_ff_from_bytes() {
  eval "local -a _fb_in=(\"\${$1[@]}\")"
  eval "local -a _fb_out=(\"\${$4[@]}\")"
  local -i _fb_b=$2 _fb_n=$3 _fb_i _fb_j=0 _fb_acc=0 _fb_bits=0 _fb_mask=$(( (1 << $2) - 1 ))
  local -a _fb_r=()
  for ((_fb_i = ${#_fb_in[@]} - 1; _fb_i >= 0; _fb_i--)); do
    ((_fb_acc |= _fb_in[_fb_i] << _fb_bits, _fb_bits += 8, 1))
    if ((_fb_bits >= _fb_b)); then
      ((_fb_r[_fb_j++] = _fb_acc & _fb_mask, _fb_acc >>= _fb_b, _fb_bits -= _fb_b, 1))
    fi
  done
  _fb_r[_fb_j++]=$_fb_acc
  for ((; _fb_j < _fb_n; _fb_j++)); do _fb_r[_fb_j]=0; done
  for ((_fb_i = _fb_n; _fb_i < _fb_j; _fb_i++)); do ((_fb_r[_fb_i] == 0)) || return 1; done
  _fb_out=("${_fb_r[@]:0:_fb_n}")
  local __sig_rc=$?
  eval "$1=(\"\${_fb_in[@]}\")"
  eval "$4=(\"\${_fb_out[@]}\")"
  return $__sig_rc
}

# __crypto_sig_ff_to_bytes LIMBS B WIDTH OUT   limbs (each below 2^B) -> WIDTH big-endian bytes
__crypto_sig_ff_to_bytes() {
  eval "local -a _tb_in=(\"\${$1[@]}\")"
  eval "local -a _tb_out=(\"\${$4[@]}\")"
  local -i _tb_b=$2 _tb_i _tb_j=0 _tb_acc=0 _tb_bits=0 _tb_cnt=${#_tb_in[@]}
  local -a _tb_r=()
  for ((_tb_i = $3 - 1; _tb_i >= 0; _tb_i--)); do
    if ((_tb_bits < 8 && _tb_j < _tb_cnt)); then
      ((_tb_acc |= _tb_in[_tb_j++] << _tb_bits, _tb_bits += _tb_b, 1))
    fi
    ((_tb_r[_tb_i] = _tb_acc & 255, _tb_acc >>= 8, _tb_bits -= 8, 1))
  done
  _tb_out=("${_tb_r[@]}")
  local __sig_rc=$?
  eval "$1=(\"\${_tb_in[@]}\")"
  eval "$4=(\"\${_tb_out[@]}\")"
  return $__sig_rc
}

# __crypto_sig_ff_load PREFIX ARRAY N / __crypto_sig_ff_store PREFIX N ARRAY   limbs between an array and the
# caller's scalar variables PREFIX0..
__crypto_sig_ff_load() {
  eval "local -a _ld_a=(\"\${$2[@]}\")"
  local -i _ld_i
  for ((_ld_i = 0; _ld_i < $3; _ld_i++)); do printf -v "$1$_ld_i" %d "${_ld_a[_ld_i]:-0}"; done
  local __sig_rc=$?
  eval "$2=(\"\${_ld_a[@]}\")"
  return $__sig_rc
}

__crypto_sig_ff_store() {
  eval "local -a _st_a=(\"\${$3[@]}\")"
  local -i _st_i
  local _st_v
  _st_a=()
  for ((_st_i = 0; _st_i < $2; _st_i++)); do _st_v=$1$_st_i; _st_a+=("${!_st_v}"); done
  local __sig_rc=$?
  eval "$3=(\"\${_st_a[@]}\")"
  return $__sig_rc
}

# __crypto_sig_ff_cmp A B   limb arrays of the same length, fully carried: status 0 when A < B
__crypto_sig_ff_less() {
  eval "local -a _fc_a=(\"\${$1[@]}\")"
  eval "local -a _fc_b=(\"\${$2[@]}\")"
  local -i _fc_i
  for ((_fc_i = ${#_fc_a[@]} - 1; _fc_i >= 0; _fc_i--)); do
    ((_fc_a[_fc_i] < _fc_b[_fc_i])) && return 0
    ((_fc_a[_fc_i] > _fc_b[_fc_i])) && return 1
  done
  eval "$1=(\"\${_fc_a[@]}\")"
  eval "$2=(\"\${_fc_b[@]}\")"
  return 1
  local __sig_rc=$?
  eval "$1=(\"\${_fc_a[@]}\")"
  eval "$2=(\"\${_fc_b[@]}\")"
  return $__sig_rc
}

# __crypto_sig_ff_r2 MOD N B SQR_EXPR MUL_EXPR ACC BASE OUT_RM
# Leaves R^2 mod MOD (lazy) in the caller's scalars ACC0.., and R mod MOD (reduced) in the array
# OUT_RM.  SQR_EXPR and MUL_EXPR are the names of variables holding the expressions
# "ACC = ACC^2" and "ACC = ACC*BASE" for this modulus.
#   R mod m: 2^L - m for L the bit length of m, doubled mod m up to 2^(B*N);
#   R^2 mod m: (2R)^(B*N) by Montgomery square-and-multiply, as (2R)^k stands for 2^k.
__crypto_sig_ff_r2() {
  eval "local -a _r2_m=(\"\${$1[@]}\")"
  eval "local -a _r2_rm=(\"\${$8[@]}\")"
  local -i _r2_n=$2 _r2_b=$3 _r2_i _r2_k _r2_l=0 _r2_v _r2_c _r2_mask=$(( (1 << $3) - 1 )) _r2_e=$(( $2 * $3 ))
  local -a _r2_x=() _r2_mm=()
  local _r2_sq=${!4}1 _r2_mul=${!5}1
  for ((_r2_i = 0; _r2_i < _r2_n; _r2_i++)); do _r2_mm[_r2_i]=${_r2_m[_r2_i]:-0}; done
  for ((_r2_i = _r2_n - 1; _r2_i >= 0; _r2_i--)); do
    if ((_r2_mm[_r2_i])); then
      _r2_v=${_r2_mm[_r2_i]}; _r2_l=$((_r2_i * _r2_b))
      while ((_r2_v)); do ((_r2_l++, _r2_v >>= 1, 1)); done
      break
    fi
  done
  ((_r2_l > 1 && _r2_l + 2 <= _r2_e)) || return 1
  # x = 2^L - m
  _r2_c=0
  for ((_r2_i = 0; _r2_i < _r2_n; _r2_i++)); do
    ((_r2_v = (_r2_i == _r2_l / _r2_b ? 1 << _r2_l % _r2_b : 0) - _r2_mm[_r2_i] - _r2_c,
      _r2_c = _r2_v < 0, _r2_x[_r2_i] = _r2_v & _r2_mask, 1))
  done
  # double mod m: L+1 .. B*N for R, and once more for 2R
  for ((_r2_k = _r2_l; _r2_k <= _r2_e; _r2_k++)); do
    ((_r2_k == _r2_e)) && _r2_rm=("${_r2_x[@]}")
    _r2_c=0
    for ((_r2_i = 0; _r2_i < _r2_n; _r2_i++)); do
      ((_r2_v = _r2_x[_r2_i] << 1 | _r2_c, _r2_c = _r2_v >> _r2_b, _r2_x[_r2_i] = _r2_v & _r2_mask, 1))
    done
    if ! __crypto_sig_ff_less _r2_x _r2_mm; then
      _r2_c=0
      for ((_r2_i = 0; _r2_i < _r2_n; _r2_i++)); do
        ((_r2_v = _r2_x[_r2_i] - _r2_mm[_r2_i] - _r2_c, _r2_c = _r2_v < 0, _r2_x[_r2_i] = _r2_v & _r2_mask, 1))
      done
    fi
  done
  __crypto_sig_ff_load "$6" _r2_x "$_r2_n"; __crypto_sig_ff_load "$7" _r2_x "$_r2_n"
  for ((_r2_k = 0; _r2_e >> _r2_k > 1; _r2_k++)); do :; done      # _r2_k = index of the top bit of B*N
  for ((_r2_k--; _r2_k >= 0; _r2_k--)); do
    ((_r2_sq, 1))
    ((_r2_e >> _r2_k & 1)) && ((_r2_mul, 1))
  done
  eval "$1=(\"\${_r2_m[@]}\")"
  eval "$8=(\"\${_r2_rm[@]}\")"
  return 0
  local __sig_rc=$?
  eval "$1=(\"\${_r2_m[@]}\")"
  eval "$8=(\"\${_r2_rm[@]}\")"
  return $__sig_rc
}

__crypto_sig_bn_pow_public() { # BASE EXP_BYTES MOD OUT_BYTES   (BASE, MOD: 26-bit limbs; MOD odd)
  eval "local -a _bp_base=(\"\${$1[@]}\")"
  eval "local -a _bp_exp=(\"\${$2[@]}\")"
  eval "local -a _bp_mod=(\"\${$3[@]}\")"
  eval "local -a _bp_out=(\"\${$4[@]}\")"
  local -i _bp_count=${#_bp_mod[@]} _bp_n _bp_i _bp_bit _bp_l=0 _bp_v _bp_on=0
  local _bp_cmp _bp_sq _bp_ml
  local -a _bp_rm=() _bp_res=() _bp_one=(1) _bp_vars=() _bp_m=()
  ((_bp_count > 0 && (_bp_mod[0] & 1) == 1)) || return 1
  __crypto_sig_bn_compare _bp_base _bp_mod _bp_cmp; ((_bp_cmp < 0)) || return 1
  for ((_bp_i = _bp_count - 1; _bp_i >= 0; _bp_i--)); do
    if ((_bp_mod[_bp_i])); then
      _bp_v=${_bp_mod[_bp_i]}; _bp_l=$((_bp_i * 26))
      while ((_bp_v)); do ((_bp_l++, _bp_v >>= 1, 1)); done
      break
    fi
  done
  ((_bp_l > 1)) || return 1
  _bp_n=$(( (_bp_l + 2 + 25) / 26 ))              # R = 2^(26 n) is at least 4 times the modulus
  for ((_bp_i = 0; _bp_i < _bp_n; _bp_i++)); do
    _bp_m[_bp_i]=${_bp_mod[_bp_i]:-0}
    _bp_vars+=("_ra$_bp_i" "_rb$_bp_i" "_t$_bp_i" "_q$_bp_i")
  done
  local "${_bp_vars[@]}" _u _c
  # the two expressions: _ra = _ra^2 and _ra = _ra * _rb
  __crypto_sig_ff_gen _bp_m "$_bp_n" 26 _bp_ml _bp_sq _ra _rb _ra
  _bp_ml+=, _bp_sq+=,
  # _ra = R^2; then BASE into Montgomery form (BASE * R^2), kept in _rb
  __crypto_sig_ff_r2 _bp_m "$_bp_n" 26 _bp_sq _bp_ml _ra _rb _bp_rm || return 1
  _bp_sq+=1 _bp_ml+=1
  __crypto_sig_ff_load _rb _bp_base "$_bp_n"; ((_bp_ml))
  __crypto_sig_ff_store _ra "$_bp_n" _bp_res; __crypto_sig_ff_load _rb _bp_res "$_bp_n"
  # square and multiply from the top bit of the exponent; the result is 1 (that is R) for exponent 0
  __crypto_sig_ff_load _ra _bp_rm "$_bp_n"
  for ((_bp_i = 0; _bp_i < ${#_bp_exp[@]}; _bp_i++)); do
    for ((_bp_bit = 7; _bp_bit >= 0; _bp_bit--)); do
      ((_bp_on)) && ((_bp_sq))
      if ((_bp_exp[_bp_i] >> _bp_bit & 1)); then ((_bp_ml)); _bp_on=1; fi
    done
  done
  # out of Montgomery form: a result in [0, m], where m itself stands for 0
  __crypto_sig_ff_load _rb _bp_one "$_bp_n"; ((_bp_ml))
  __crypto_sig_ff_store _ra "$_bp_n" _bp_res
  if [[ "${_bp_res[*]}" == "${_bp_m[*]}" ]]; then
    for ((_bp_i = 0; _bp_i < _bp_n; _bp_i++)); do _bp_res[_bp_i]=0; done
  fi
  __crypto_sig_ff_to_bytes _bp_res 26 "$(( (_bp_count * 26 + 7) / 8 ))" _bp_out
  local __sig_rc=$?
  eval "$1=(\"\${_bp_base[@]}\")"
  eval "$2=(\"\${_bp_exp[@]}\")"
  eval "$3=(\"\${_bp_mod[@]}\")"
  eval "$4=(\"\${_bp_out[@]}\")"
  return $__sig_rc
}

__crypto_sig_rsa_public_op() { # N E SIGNATURE_BYTES OUT_BYTES
  eval "local -a _rpo_n=(\"\${$1[@]}\")"
  eval "local -a _rpo_e=(\"\${$2[@]}\")"
  eval "local -a _rpo_sig=(\"\${$3[@]}\")"
  eval "local -a _rpo_out=(\"\${$4[@]}\")"
  local limbs=${#_rpo_n[@]}
  local -a n=("${_rpo_n[@]}") e=("${_rpo_e[@]}") sig=("${_rpo_sig[@]}") base=() result=()
  __crypto_sig_bn_from_bytes sig base "$limbs" || return 1
  __crypto_sig_bn_pow_public base e n result || return 1
  local top=${_rpo_n[${#_rpo_n[@]}-1]} bits=0 i width
  while ((top)); do bits=$((bits+1)); top=$((top>>1)); done
  width=$(( ((${#_rpo_n[@]}-1)*26+bits+7)/8 ))
  while ((${#result[@]}>width)); do result=("${result[@]:1}"); done
  while ((${#result[@]}<width)); do result=(0 "${result[@]}"); done
  _rpo_out=("${result[@]}")
  local __sig_rc=$?
  eval "$1=(\"\${_rpo_n[@]}\")"
  eval "$2=(\"\${_rpo_e[@]}\")"
  eval "$3=(\"\${_rpo_sig[@]}\")"
  eval "$4=(\"\${_rpo_out[@]}\")"
  return $__sig_rc
}
fi
