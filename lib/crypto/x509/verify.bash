
# See verify.  bash 4.3+: bashcurl's bash_cert.sh, a bounded X.509 profile in pure bash: DER
# parsing, chain building to a PEM trust bundle (matched by Subject, then fully parsed), name and
# time checks, and RSA PKCS#1 v1.5, RSA-PSS (SHA-256), ECDSA P-256 and P-384 signatures.  The tls
# module uses the internal functions (__crypto_x509_tls_certificate_message, __crypto_x509_verify_peer_chain,
# __crypto_x509_verify_certificate_verify); crypto.x509.verify checks a PEM chain file.  Errors in X509_ERROR.
# Written for bash 4.3+: an older bash runs the portable default instead.
#if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/crypto/x509/verify"; return; fi
if shlibs.bashbefore 4 3; then return 1; fi

shlibs.import data.bytes.fromhex data.bytes.tohex data.bytes.eq_fast crypto.hash.sha256 crypto.hash.sha384

__CRYPTO_X509_RADIX=67108864
__CRYPTO_X509_MASK=67108863
X509_ERROR=
declare -Ag __CRYPTO_X509_BASE64_INDEX=()
if ((${#__CRYPTO_X509_BASE64_INDEX[@]}==0)); then
  _bcert_b64_alphabet='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
  for ((_bcert_b64_i=0;_bcert_b64_i<64;_bcert_b64_i++)); do
    __CRYPTO_X509_BASE64_INDEX[${_bcert_b64_alphabet:_bcert_b64_i:1}]=$_bcert_b64_i
  done
  unset _bcert_b64_alphabet _bcert_b64_i
fi

__crypto_x509_bn_from_bytes() { # BYTE_ARRAY OUT LIMBS
  __crypto_x509_ff_from_bytes "$1" 26 "$3" "$2"
}

__crypto_x509_bn_compare() { # A B OUT
  local -n _bc_a=$1 _bc_b=$2 _bc_out=$3
  local _bc_idx _bc_cmp=0
  for ((_bc_idx=${#_bc_a[@]}-1;_bc_idx>=0;_bc_idx--)); do
    if ((_bc_a[_bc_idx] > _bc_b[_bc_idx])); then _bc_cmp=1; break; fi
    if ((_bc_a[_bc_idx] < _bc_b[_bc_idx])); then _bc_cmp=-1; break; fi
  done
  _bc_out=$_bc_cmp
}

__crypto_x509_bn_is_zero() { # A
  local -n _bz_a=$1
  local _bz_v
  for _bz_v in "${_bz_a[@]}"; do ((_bz_v==0)) || return 1; done
  return 0
}

__crypto_x509_bn_is_one() { # A
  local -n _bo_a=$1
  local _bo_i
  ((${#_bo_a[@]}>0 && _bo_a[0]==1)) || return 1
  for ((_bo_i=1;_bo_i<${#_bo_a[@]};_bo_i++)); do ((_bo_a[_bo_i]==0)) || return 1; done
}

__crypto_x509_bn_shift_right_one() { # IN OUT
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
__crypto_x509_bn_mod_inverse_binary() { # A MODULUS OUT
  local -n _bi_a=$1 _bi_mod=$2 _bi_out=$3
  local _bi_cmp _bi_i _bi_val _bi_carry
  local -a _bi_u=("${_bi_a[@]}") _bi_v=("${_bi_mod[@]}") _bi_x1=() _bi_x2=() _bi_tmp=() _bi_sum=()
  _bi_x1=(1); for ((_bi_i=1;_bi_i<${#_bi_mod[@]};_bi_i++)); do _bi_x1+=(0); done
  _bi_x2=(); for ((_bi_i=0;_bi_i<${#_bi_mod[@]};_bi_i++)); do _bi_x2+=(0); done
  __crypto_x509_bn_is_zero _bi_u && return 1
  while ! __crypto_x509_bn_is_one _bi_u && ! __crypto_x509_bn_is_one _bi_v; do
    __crypto_x509_bn_is_zero _bi_u && return 1
    while (((_bi_u[0]&1)==0)); do
      __crypto_x509_bn_shift_right_one _bi_u _bi_tmp; _bi_u=("${_bi_tmp[@]}")
      if (((_bi_x1[0]&1)==0)); then
        __crypto_x509_bn_shift_right_one _bi_x1 _bi_tmp; _bi_x1=("${_bi_tmp[@]}")
      else
        _bi_sum=(); _bi_carry=0
        for ((_bi_i=0;_bi_i<${#_bi_mod[@]};_bi_i++)); do
          _bi_val=$((_bi_x1[_bi_i]+_bi_mod[_bi_i]+_bi_carry)); _bi_sum+=($((_bi_val&__CRYPTO_X509_MASK))); _bi_carry=$((_bi_val>>26))
        done
        _bi_sum+=($_bi_carry); _bi_carry=0
        for ((_bi_i=${#_bi_sum[@]}-1;_bi_i>=0;_bi_i--)); do
          _bi_val=${_bi_sum[_bi_i]}; _bi_sum[_bi_i]=$(((_bi_val>>1)|(_bi_carry<<25))); _bi_carry=$((_bi_val&1))
        done
        _bi_x1=("${_bi_sum[@]:0:${#_bi_mod[@]}}")
      fi
    done
    while (((_bi_v[0]&1)==0)); do
      __crypto_x509_bn_shift_right_one _bi_v _bi_tmp; _bi_v=("${_bi_tmp[@]}")
      if (((_bi_x2[0]&1)==0)); then
        __crypto_x509_bn_shift_right_one _bi_x2 _bi_tmp; _bi_x2=("${_bi_tmp[@]}")
      else
        _bi_sum=(); _bi_carry=0
        for ((_bi_i=0;_bi_i<${#_bi_mod[@]};_bi_i++)); do
          _bi_val=$((_bi_x2[_bi_i]+_bi_mod[_bi_i]+_bi_carry)); _bi_sum+=($((_bi_val&__CRYPTO_X509_MASK))); _bi_carry=$((_bi_val>>26))
        done
        _bi_sum+=($_bi_carry); _bi_carry=0
        for ((_bi_i=${#_bi_sum[@]}-1;_bi_i>=0;_bi_i--)); do
          _bi_val=${_bi_sum[_bi_i]}; _bi_sum[_bi_i]=$(((_bi_val>>1)|(_bi_carry<<25))); _bi_carry=$((_bi_val&1))
        done
        _bi_x2=("${_bi_sum[@]:0:${#_bi_mod[@]}}")
      fi
    done
    __crypto_x509_bn_compare _bi_u _bi_v _bi_cmp
    if ((_bi_cmp>=0)); then
      __crypto_x509_bn_sub _bi_u _bi_v _bi_mod _bi_tmp; _bi_u=("${_bi_tmp[@]}")
      __crypto_x509_bn_sub _bi_x1 _bi_x2 _bi_mod _bi_tmp; _bi_x1=("${_bi_tmp[@]}")
    else
      __crypto_x509_bn_sub _bi_v _bi_u _bi_mod _bi_tmp; _bi_v=("${_bi_tmp[@]}")
      __crypto_x509_bn_sub _bi_x2 _bi_x1 _bi_mod _bi_tmp; _bi_x2=("${_bi_tmp[@]}")
    fi
  done
  if __crypto_x509_bn_is_one _bi_u; then _bi_out=("${_bi_x1[@]}")
  elif __crypto_x509_bn_is_one _bi_v; then _bi_out=("${_bi_x2[@]}")
  else return 1
  fi
}

__crypto_x509_bn_add() { # A B MOD OUT
  local -n _ba_a=$1 _ba_b=$2 _ba_m=$3 _ba_o=$4
  local _ba_count=${#_ba_m[@]} _ba_idx _ba_v _ba_carry=0 _ba_borrow=0 _ba_cmp
  local -a s=() me=("${_ba_m[@]}" 0)
  for ((_ba_idx=0;_ba_idx<_ba_count;_ba_idx++)); do _ba_v=$((_ba_a[_ba_idx]+_ba_b[_ba_idx]+_ba_carry)); s+=("$((_ba_v&__CRYPTO_X509_MASK))"); _ba_carry=$((_ba_v>>26)); done
  s+=("$_ba_carry")
  __crypto_x509_bn_compare s me _ba_cmp
  if ((_ba_cmp>=0)); then
    for ((_ba_idx=0;_ba_idx<_ba_count;_ba_idx++)); do _ba_v=$((s[_ba_idx]-me[_ba_idx]-_ba_borrow)); if ((_ba_v<0)); then _ba_v=$((_ba_v+__CRYPTO_X509_RADIX)); _ba_borrow=1; else _ba_borrow=0; fi; s[_ba_idx]=$_ba_v; done
    s[_ba_count]=$((s[_ba_count]-_ba_borrow))
  fi
  _ba_o=("${s[@]:0:_ba_count}")
}

__crypto_x509_bn_sub() { # A B MOD OUT
  local -n _bs_a=$1 _bs_b=$2 _bs_m=$3 _bs_o=$4
  local _bs_count=${#_bs_m[@]} _bs_idx _bs_v _bs_borrow=0 _bs_carry=0
  local -a d=()
  for ((_bs_idx=0;_bs_idx<_bs_count;_bs_idx++)); do _bs_v=$((_bs_a[_bs_idx]-_bs_b[_bs_idx]-_bs_borrow)); if ((_bs_v<0)); then _bs_v=$((_bs_v+__CRYPTO_X509_RADIX)); _bs_borrow=1; else _bs_borrow=0; fi; d+=("$_bs_v"); done
  if ((_bs_borrow)); then for ((_bs_idx=0;_bs_idx<_bs_count;_bs_idx++)); do _bs_v=$((d[_bs_idx]+_bs_m[_bs_idx]+_bs_carry)); d[_bs_idx]=$((_bs_v&__CRYPTO_X509_MASK)); _bs_carry=$((_bs_v>>26)); done; fi
  _bs_o=("${d[@]}")
}

# CIOS Montgomery multiplication; modulus must be odd and operands reduced.
__crypto_x509_mont_mul() { # A B MOD N0INV OUT
  local -n _bm_a=$1 _bm_b=$2 _bm_m=$3 _bm_o=$5
  local _bm_count=${#_bm_m[@]} _bm_n0inv=$4 _bm_i _bm_j _bm_v _bm_carry _bm_q _bm_cmp _bm_borrow=0
  local -a t=() ext=() result=()
  for ((_bm_i=0;_bm_i<_bm_count+2;_bm_i++)); do t+=(0); done
  for ((_bm_i=0;_bm_i<_bm_count;_bm_i++)); do
    _bm_carry=0
    for ((_bm_j=0;_bm_j<_bm_count;_bm_j++)); do _bm_v=$((t[_bm_j]+_bm_a[_bm_j]*_bm_b[_bm_i]+_bm_carry)); t[_bm_j]=$((_bm_v&__CRYPTO_X509_MASK)); _bm_carry=$((_bm_v>>26)); done
    _bm_v=$((t[_bm_count]+_bm_carry)); t[_bm_count]=$((_bm_v&__CRYPTO_X509_MASK)); t[_bm_count+1]=$((t[_bm_count+1]+(_bm_v>>26)))
    _bm_q=$(((t[0]*_bm_n0inv)&__CRYPTO_X509_MASK)); _bm_carry=0
    _bm_v=$((t[0]+_bm_q*_bm_m[0])); _bm_carry=$((_bm_v>>26))
    for ((_bm_j=1;_bm_j<_bm_count;_bm_j++)); do _bm_v=$((t[_bm_j]+_bm_q*_bm_m[_bm_j]+_bm_carry)); t[_bm_j-1]=$((_bm_v&__CRYPTO_X509_MASK)); _bm_carry=$((_bm_v>>26)); done
    _bm_v=$((t[_bm_count]+_bm_carry)); t[_bm_count-1]=$((_bm_v&__CRYPTO_X509_MASK)); t[_bm_count]=$((t[_bm_count+1]+(_bm_v>>26))); t[_bm_count+1]=0
  done
  for ((_bm_i=0;_bm_i<_bm_count;_bm_i++)); do result+=("${t[_bm_i]}"); done
  ext=("${_bm_m[@]}" 0)
  local -a rext=("${result[@]}" "${t[_bm_count]}")
  __crypto_x509_bn_compare rext ext _bm_cmp
  if ((_bm_cmp>=0)); then
    for ((_bm_i=0;_bm_i<_bm_count;_bm_i++)); do _bm_v=$((result[_bm_i]-_bm_m[_bm_i]-_bm_borrow)); if ((_bm_v<0)); then _bm_v=$((_bm_v+__CRYPTO_X509_RADIX)); _bm_borrow=1; else _bm_borrow=0; fi; result[_bm_i]=$_bm_v; done
  fi
  _bm_o=("${result[@]}")
}

__crypto_x509_mont_setup() { # MOD OUT_N0INV OUT_R OUT_R2
  local -n _bms_m=$1 _bms_n0=$2 _bms_r=$3 _bms_r2=$4
  local _bms_count=${#_bms_m[@]} i x=1 k
  for ((k=0;k<5;k++)); do x=$(((x*(2-_bms_m[0]*x))&__CRYPTO_X509_MASK)); done
  _bms_n0=$(((__CRYPTO_X509_RADIX-x)&__CRYPTO_X509_MASK))
  _bms_r=(); for ((i=0;i<_bms_count;i++)); do _bms_r+=(0); done; _bms_r[0]=1
  local -a _bms_double=()
  for ((i=0;i<_bms_count*26;i++)); do __crypto_x509_bn_add _bms_r _bms_r _bms_m _bms_double; _bms_r=("${_bms_double[@]}"); done
  _bms_r2=("${_bms_r[@]}")
  for ((i=0;i<_bms_count*26;i++)); do __crypto_x509_bn_add _bms_r2 _bms_r2 _bms_m _bms_double; _bms_r2=("${_bms_double[@]}"); done
}

__crypto_x509_der_read() { # ARRAY POS TAG CONTENT_OFFSET LENGTH NEXT
  local -n _dr_a=$1 _dr_tag=$3 _dr_off=$4 _dr_len=$5 _dr_next=$6
  local p=$2 first count v i tagv
  ((p>=0 && p<${#_dr_a[@]})) || return 1
  first=${_dr_a[p]}; tagv=$first; (( (first&31) != 31 )) || return 1; p=$((p+1))
  ((p<${#_dr_a[@]})) || return 1
  first=${_dr_a[p]}; p=$((p+1))
  if ((first<128)); then v=$first
  else
    count=$((first&127)); ((count>0 && count<=4 && p+count<=${#_dr_a[@]})) || return 1
    (( _dr_a[p] != 0 )) || return 1
    v=0; for ((i=0;i<count;i++)); do v=$((v*256+_dr_a[p+i])); done
    ((v>=128)) || return 1
    p=$((p+count))
  fi
  ((p+v<=${#_dr_a[@]})) || return 1
  _dr_tag=$tagv; _dr_off=$p; _dr_len=$v; _dr_next=$((p+v))
}

__crypto_x509_oid_text() { # ARRAY OFF LEN OUT
  local -n _ot_a=$1 _ot_out=$4
  local pos=$2 end=$(( $2+$3 )) v n first=1
  (( $3>0 && end<=${#_ot_a[@]} )) || return 1
  v=${_ot_a[pos]}
  if ((v<40)); then _ot_out="0.$v"; elif ((v<80)); then _ot_out="1.$((v-40))"; else _ot_out="2.$((v-80))"; fi
  pos=$((pos+1))
  while ((pos<end)); do
    n=0
    while :; do ((pos<end)) || return 1; v=${_ot_a[pos]}; pos=$((pos+1)); n=$((n*128+(v&127))); (( (v&128)==0 )) && break; done
    _ot_out+=".$n"
  done
}

# Accept the bounded SHA-256 RSASSA-PSS X.509 profile: MGF1/SHA-256,
# 32-byte salt, trailerField 1. Parameters outside this profile fail closed.
__crypto_x509_cert_pss_params_supported() { # ALGORITHM_IDENTIFIER_CONTENTS
  local -n _psp_alg=$1
  local _psp_tag _psp_off _psp_len _psp_next _psp_oid _psp_pos=0 _psp_field_next _psp_inner_oid
  local -a _psp_params=() _psp_hashalg=() _psp_mgf=() _psp_mgfparam=() _psp_integer=()
  __crypto_x509_der_read _psp_alg 0 _psp_tag _psp_off _psp_len _psp_next || return 1
  (( _psp_tag==48 )) || return 1
  _psp_params=("${_psp_alg[@]:_psp_off:_psp_len}")
  __crypto_x509_der_read _psp_params 0 _psp_tag _psp_off _psp_len _psp_next || return 1
  (( _psp_tag==6 )) || return 1
  __crypto_x509_oid_text _psp_params "$_psp_off" "$_psp_len" _psp_oid || return 1
  [[ $_psp_oid == 1.2.840.113549.1.1.10 ]] || return 1
  _psp_pos=$_psp_next
  __crypto_x509_der_read _psp_params "$_psp_pos" _psp_tag _psp_off _psp_len _psp_next || return 1
  (( _psp_tag==48 && _psp_next==${#_psp_params[@]} )) || return 1
  local -a _psp_fields=("${_psp_params[@]:_psp_off:_psp_len}")
  _psp_pos=0
  # hashAlgorithm [0] EXPLICIT AlgorithmIdentifier(SHA-256)
  __crypto_x509_der_read _psp_fields "$_psp_pos" _psp_tag _psp_off _psp_len _psp_next || return 1
  (( _psp_tag==160 )) || return 1
  _psp_field_next=$_psp_next
  _psp_hashalg=("${_psp_fields[@]:_psp_off:_psp_len}")
  __crypto_x509_der_read _psp_hashalg 0 _psp_tag _psp_off _psp_len _psp_next || return 1
  (( _psp_tag==48 )) || return 1
  local -a _psp_hash_id=("${_psp_hashalg[@]:_psp_off:_psp_len}")
  __crypto_x509_der_read _psp_hash_id 0 _psp_tag _psp_off _psp_len _psp_next || return 1
  (( _psp_tag==6 )) || return 1
  __crypto_x509_oid_text _psp_hash_id "$_psp_off" "$_psp_len" _psp_inner_oid || return 1
  [[ $_psp_inner_oid == 2.16.840.1.101.3.4.2.1 ]] || return 1
  _psp_pos=$_psp_next
  if ((_psp_pos<${#_psp_hash_id[@]})); then
    __crypto_x509_der_read _psp_hash_id "$_psp_pos" _psp_tag _psp_off _psp_len _psp_next || return 1
    (( _psp_tag==5 && _psp_len==0 && _psp_next==${#_psp_hash_id[@]} )) || return 1
  fi
  # maskGenAlgorithm [1] EXPLICIT AlgorithmIdentifier(MGF1, SHA-256)
  _psp_pos=$_psp_field_next
  __crypto_x509_der_read _psp_fields "$_psp_pos" _psp_tag _psp_off _psp_len _psp_next || return 1
  (( _psp_tag==161 )) || return 1
  _psp_field_next=$_psp_next
  _psp_mgf=("${_psp_fields[@]:_psp_off:_psp_len}")
  __crypto_x509_der_read _psp_mgf 0 _psp_tag _psp_off _psp_len _psp_next || return 1
  (( _psp_tag==48 )) || return 1
  local -a _psp_mgf_id=("${_psp_mgf[@]:_psp_off:_psp_len}")
  __crypto_x509_der_read _psp_mgf_id 0 _psp_tag _psp_off _psp_len _psp_next || return 1
  (( _psp_tag==6 )) || return 1
  __crypto_x509_oid_text _psp_mgf_id "$_psp_off" "$_psp_len" _psp_inner_oid || return 1
  [[ $_psp_inner_oid == 1.2.840.113549.1.1.8 ]] || return 1
  __crypto_x509_der_read _psp_mgf_id "$_psp_next" _psp_tag _psp_off _psp_len _psp_next || return 1
  (( _psp_tag==48 && _psp_next==${#_psp_mgf_id[@]} )) || return 1
  _psp_mgfparam=("${_psp_mgf_id[@]:_psp_off:_psp_len}")
  __crypto_x509_der_read _psp_mgfparam 0 _psp_tag _psp_off _psp_len _psp_next || return 1
  (( _psp_tag==6 )) || return 1
  __crypto_x509_oid_text _psp_mgfparam "$_psp_off" "$_psp_len" _psp_inner_oid || return 1
  [[ $_psp_inner_oid == 2.16.840.1.101.3.4.2.1 ]] || return 1
  _psp_pos=$_psp_next
  if ((_psp_pos<${#_psp_mgfparam[@]})); then
    __crypto_x509_der_read _psp_mgfparam "$_psp_pos" _psp_tag _psp_off _psp_len _psp_next || return 1
    (( _psp_tag==5 && _psp_len==0 && _psp_next==${#_psp_mgfparam[@]} )) || return 1
  fi
  # saltLength [2] EXPLICIT INTEGER 32; optional trailerField must be 1.
  _psp_pos=$_psp_field_next
  __crypto_x509_der_read _psp_fields "$_psp_pos" _psp_tag _psp_off _psp_len _psp_next || return 1
  (( _psp_tag==162 )) || return 1
  _psp_field_next=$_psp_next
  _psp_integer=("${_psp_fields[@]:_psp_off:_psp_len}")
  __crypto_x509_der_read _psp_integer 0 _psp_tag _psp_off _psp_len _psp_next || return 1
  (( _psp_tag==2 && _psp_len==1 && _psp_integer[_psp_off]==32 )) || return 1
  _psp_pos=$_psp_field_next
  if ((_psp_pos<${#_psp_fields[@]})); then
    __crypto_x509_der_read _psp_fields "$_psp_pos" _psp_tag _psp_off _psp_len _psp_next || return 1
    (( _psp_tag==163 )) || return 1
    _psp_field_next=$_psp_next
    _psp_integer=("${_psp_fields[@]:_psp_off:_psp_len}")
    __crypto_x509_der_read _psp_integer 0 _psp_tag _psp_off _psp_len _psp_next || return 1
    (( _psp_tag==2 && _psp_len==1 && _psp_integer[_psp_off]==1 && _psp_next==${#_psp_integer[@]} )) || return 1
    _psp_pos=$_psp_field_next
  fi
  ((_psp_pos==${#_psp_fields[@]}))
}

__crypto_x509_ascii_from_bytes() { # ARRAY OUT
  local -n _af_a=$1 _af_out=$2
  local i c s= oct
  for ((i=0;i<${#_af_a[@]};i++)); do c=${_af_a[i]}; ((c>=32 && c<=126)) || return 1; printf -v oct '%03o' "$c"; printf -v c '%b' "\\$oct"; s+=$c; done
  _af_out=$s
}

__crypto_x509_time_to_epoch() { # ASCII OUT
  local v=$1 year month day hour minute second y era yoe mp doy doe
  local -n _te_out=$2
  if [[ $v =~ ^[0-9]{12}Z$ ]]; then
    year=$((10#${v:0:2})); if ((year<50)); then year=$((year+2000)); else year=$((year+1900)); fi
    month=$((10#${v:2:2})); day=$((10#${v:4:2})); hour=$((10#${v:6:2})); minute=$((10#${v:8:2})); second=$((10#${v:10:2}))
  elif [[ $v =~ ^[0-9]{14}Z$ ]]; then
    year=$((10#${v:0:4})); month=$((10#${v:4:2})); day=$((10#${v:6:2})); hour=$((10#${v:8:2})); minute=$((10#${v:10:2})); second=$((10#${v:12:2}))
  else return 1; fi
  ((month>=1 && month<=12 && day>=1 && day<=31 && hour<24 && minute<60 && second<60)) || return 1
  y=$year; ((month<=2)) && y=$((y-1)); era=$((y/400)); yoe=$((y-era*400)); mp=$((month+(month>2?-3:9)))
  doy=$(((153*mp+2)/5+day-1)); doe=$((yoe*365+yoe/4-yoe/100+doy))
  _te_out=$(((era*146097+doe-719468)*86400+hour*3600+minute*60+second))
}

# Parse a DER certificate into BCERT_* fields. Unknown critical extensions are
# rejected; supported public keys are RSA and P-256 EC.
__crypto_x509_cert_parse() { # DER_ARRAY
  local -n _cp_der=$1
  local tag off len next p outer_end tbs_start tbs_end serial_start sigalg_start issuer_start issuer_end spkialg_end
  local validity_start validity_end subject_start subject_end spki_start spki_end ext_off ext_len ext_next
  local oid critical ca=0 ext_usage=0 digital_sig=0 key_cert_sign=0 server_auth=0
  local -a cert=() tbs=() alg=() sigalg_der=() tbs_sigalg_der=() valid=() rsa=() spki=() bit=() san=() bc=() extseq=() ext=() val=()
  local -a modbytes=() expbytes=() ecpoint=() curvealg=()
  __crypto_x509_der_read _cp_der 0 tag off len next || { X509_ERROR='invalid DER certificate'; return 1; }
  ((tag==48 && next==${#_cp_der[@]})) || { X509_ERROR='certificate must be one DER sequence'; return 1; }
  cert=("${_cp_der[@]:off:len}")
  __crypto_x509_der_read cert 0 tag tbs_start len tbs_end || return 1
  ((tag==48)) || return 1
  tbs=("${cert[@]:tbs_start:len}")
  p=$tbs_end
  __crypto_x509_der_read cert "$p" tag off len next || return 1
  ((tag==48)) || return 1
  alg=("${cert[@]:off:len}")
  sigalg_der=("${cert[@]:p:$((next-p))}")
  __crypto_x509_der_read cert "$next" tag off len outer_end || return 1
  ((tag==3 && len>1 && cert[off]==0)) || return 1
  __CRYPTO_X509_CERT_SIG=("${cert[@]:$((off+1)):$((len-1))}")
  __crypto_x509_der_read alg 0 tag off len next || return 1
  __crypto_x509_oid_text alg "$off" "$len" __CRYPTO_X509_CERT_SIG_OID || return 1
  __CRYPTO_X509_CERT_SIG_PSS=0
  case $__CRYPTO_X509_CERT_SIG_OID in
    1.2.840.113549.1.1.5|1.2.840.113549.1.1.11|1.2.840.10045.4.3.2|1.2.840.10045.4.3.3) ;;
    1.2.840.113549.1.1.10)
      __crypto_x509_cert_pss_params_supported sigalg_der || { X509_ERROR='unsupported RSASSA-PSS certificate parameters'; return 1; }
      __CRYPTO_X509_CERT_SIG_PSS=1 ;;
    *) X509_ERROR="unsupported certificate signature OID $__CRYPTO_X509_CERT_SIG_OID"; return 1 ;;
  esac
  __CRYPTO_X509_CERT_TBS=("${cert[@]:0:tbs_end}")
  p=0; __crypto_x509_der_read tbs "$p" tag off len next || return 1
  ((tag==160)) && p=$next
  __crypto_x509_der_read tbs "$p" tag off len next || return 1; ((tag==2)) || return 1; p=$next
  sigalg_start=$p
  __crypto_x509_der_read tbs "$p" tag off len next || return 1; ((tag==48)) || return 1
  tbs_sigalg_der=("${tbs[@]:sigalg_start:$((next-sigalg_start))}")
  data.bytes.eq_fast sigalg_der tbs_sigalg_der || { X509_ERROR='certificate signature algorithms do not match'; return 1; }
  local -a tbsalg=("${tbs[@]:$off:$len}")
  p=$next
  __crypto_x509_der_read tbsalg 0 tag off len next || return 1
  __crypto_x509_oid_text tbsalg "$off" "$len" oid || return 1
  [[ $oid == "$__CRYPTO_X509_CERT_SIG_OID" ]] || return 1
  issuer_start=$p
  __crypto_x509_der_read tbs "$p" tag off len next || return 1; ((tag==48)) || return 1
  issuer_end=$next; p=$next; validity_start=$p
  __crypto_x509_der_read tbs "$p" tag off len next || return 1; ((tag==48)) || return 1
  validity_end=$next; valid=("${tbs[@]:$off:$len}")
  __crypto_x509_der_read valid 0 tag off len next || return 1
  local time_tag=$tag time_text
  local -a timebytes=("${valid[@]:$off:$len}")
  __crypto_x509_ascii_from_bytes timebytes time_text || return 1
  __crypto_x509_time_to_epoch "$time_text" __CRYPTO_X509_NOT_BEFORE || return 1
  __crypto_x509_der_read valid "$next" tag off len next || return 1
  time_tag=$tag; timebytes=("${valid[@]:$off:$len}")
  __crypto_x509_ascii_from_bytes timebytes time_text || return 1
  __crypto_x509_time_to_epoch "$time_text" __CRYPTO_X509_NOT_AFTER || return 1
  p=$validity_end; subject_start=$p
  __crypto_x509_der_read tbs "$p" tag off len next || return 1; ((tag==48)) || return 1
  subject_end=$next; p=$next; spki_start=$p
  __crypto_x509_der_read tbs "$p" tag off len next || return 1; ((tag==48)) || return 1
  spki_end=$next; spki=("${tbs[@]:$off:$len}")
  __crypto_x509_der_read spki 0 tag off len next || return 1; ((tag==48)) || return 1
  spkialg_end=$next
  local -a spkialg=("${spki[@]:$off:$len}")
  __crypto_x509_der_read spkialg 0 tag off len next || return 1
  __crypto_x509_oid_text spkialg "$off" "$len" __CRYPTO_X509_KEY_OID || return 1
  __CRYPTO_X509_KEY_TYPE=
  __CRYPTO_X509_KEY_CURVE=
  if [[ $__CRYPTO_X509_KEY_OID == 1.2.840.113549.1.1.1 ]]; then
    __CRYPTO_X509_KEY_TYPE=rsa
  elif [[ $__CRYPTO_X509_KEY_OID == 1.2.840.10045.2.1 ]]; then
    __CRYPTO_X509_KEY_TYPE=ec
    __crypto_x509_der_read spkialg "$next" tag off len next || return 1
    __crypto_x509_oid_text spkialg "$off" "$len" oid || return 1
    case $oid in
      1.2.840.10045.3.1.7) __CRYPTO_X509_KEY_CURVE=p256 ;;
      1.3.132.0.34) __CRYPTO_X509_KEY_CURVE=p384 ;;
      *) X509_ERROR="unsupported EC curve $oid"; return 1 ;;
    esac
  else
    X509_ERROR="unsupported certificate public-key OID $__CRYPTO_X509_KEY_OID"; return 1
  fi
  __crypto_x509_der_read spki "$spkialg_end" tag off len next || return 1; ((tag==3 && len>1 && spki[off]==0)) || return 1
  bit=("${spki[@]:$((off+1)):$((len-1))}")
  if [[ $__CRYPTO_X509_KEY_TYPE == rsa ]]; then
    __crypto_x509_der_read bit 0 tag off len next || return 1; ((tag==48)) || return 1
    rsa=("${bit[@]:$off:$len}")
    __crypto_x509_der_read rsa 0 tag off len next || return 1; ((tag==2)) || return 1
    modbytes=("${rsa[@]:$off:$len}"); [[ ${modbytes[0]} == 0 ]] && modbytes=("${modbytes[@]:1}")
    __crypto_x509_der_read rsa "$next" tag off len next || return 1; ((tag==2)) || return 1
    expbytes=("${rsa[@]:$off:$len}"); [[ ${expbytes[0]} == 0 ]] && expbytes=("${expbytes[@]:1}")
    local limbs=$((( ${#modbytes[@]}*8+25 )/26))
    __crypto_x509_bn_from_bytes modbytes __CRYPTO_X509_RSA_N "$limbs" || return 1
    __CRYPTO_X509_RSA_E=("${expbytes[@]}"); __CRYPTO_X509_RSA_WIDTH=${#modbytes[@]}
    __CRYPTO_X509_EC_QX=(); __CRYPTO_X509_EC_QY=()
  else
    local ec_width
    case $__CRYPTO_X509_KEY_CURVE in p256) ec_width=32 ;; p384) ec_width=48 ;; *) return 1 ;; esac
    ((${#bit[@]}==1+ec_width*2 && bit[0]==4)) || { X509_ERROR='invalid or unsupported EC public point'; return 1; }
    __CRYPTO_X509_EC_QX=("${bit[@]:1:ec_width}"); __CRYPTO_X509_EC_QY=("${bit[@]:1+ec_width:ec_width}")
    __CRYPTO_X509_RSA_N=(); __CRYPTO_X509_RSA_E=(); __CRYPTO_X509_RSA_WIDTH=0
  fi
  __CRYPTO_X509_CERT_ISSUER=("${tbs[@]:issuer_start:issuer_end-issuer_start}")
  __CRYPTO_X509_CERT_SUBJECT=("${tbs[@]:subject_start:subject_end-subject_start}")
  __CRYPTO_X509_CERT_DER=("${_cp_der[@]}")
  __CRYPTO_X509_CERT_CA=0; __CRYPTO_X509_DNS_NAMES=(); __CRYPTO_X509_IP_NAMES=(); __CRYPTO_X509_SAN_PRESENT=0
  __CRYPTO_X509_HAS_KEY_USAGE=0; __CRYPTO_X509_DIGITAL_SIGNATURE=0; __CRYPTO_X509_KEY_CERT_SIGN=0; __CRYPTO_X509_HAS_EKU=0; __CRYPTO_X509_SERVER_AUTH=0
  # Extensions are optional and follow SubjectPublicKeyInfo.
  p=$spki_end
  if ((p<${#tbs[@]})); then
    __crypto_x509_der_read tbs "$p" tag off len next || return 1
    ((tag==163)) || { X509_ERROR='unsupported optional TBSCertificate field'; return 1; }
    extseq=("${tbs[@]:$off:$len}")
    __crypto_x509_der_read extseq 0 tag off len next || return 1; ((tag==48)) || return 1
    ext=("${extseq[@]:$off:$len}"); p=0
    while ((p<${#ext[@]})); do
      __crypto_x509_der_read ext "$p" tag off len next || return 1; ((tag==48)) || return 1
      local -a oneext=("${ext[@]:$off:$len}"); p=$next
      __crypto_x509_der_read oneext 0 tag off len next || return 1; ((tag==6)) || return 1
      __crypto_x509_oid_text oneext "$off" "$len" oid || return 1
      local q=$next is_critical=0
      __crypto_x509_der_read oneext "$q" tag off len next || return 1
      if ((tag==1)); then ((oneext[off]!=0)) && is_critical=1; q=$next; __crypto_x509_der_read oneext "$q" tag off len next || return 1; fi
      ((tag==4)) || return 1
      val=("${oneext[@]:$off:$len}")
      case $oid in
        2.5.29.19)
          __crypto_x509_der_read val 0 tag off len next || return 1; ((tag==48)) || return 1
          bc=("${val[@]:$off:$len}")
          if ((${#bc[@]})); then
            __crypto_x509_der_read bc 0 tag off len next || return 1
            if ((tag==1)); then ((bc[off]!=0)) && __CRYPTO_X509_CERT_CA=1; fi
          fi ;;
        2.5.29.17)
          __CRYPTO_X509_SAN_PRESENT=1
          __crypto_x509_der_read val 0 tag off len next || return 1; ((tag==48)) || return 1
          san=("${val[@]:$off:$len}"); q=0
          while ((q<${#san[@]})); do
            __crypto_x509_der_read san "$q" tag off len next || return 1
            local -a namebytes=("${san[@]:$off:$len}")
            local name iphex
            if ((tag==130)); then __crypto_x509_ascii_from_bytes namebytes name || return 1; __CRYPTO_X509_DNS_NAMES+=("$name")
            elif ((tag==135 && (len==4 || len==16))); then local iphex; data.bytes.tohex namebytes iphex; __CRYPTO_X509_IP_NAMES+=("$iphex")
            fi
            q=$next
          done ;;
        2.5.29.15)
          __CRYPTO_X509_HAS_KEY_USAGE=1
          __crypto_x509_der_read val 0 tag off len next || return 1
          ((tag==3 && len>=2 && val[off]<=7)) || return 1
          (( val[off+1] & 128 )) && __CRYPTO_X509_DIGITAL_SIGNATURE=1
          (( len>=2 && (val[off+1] & 4) )) && __CRYPTO_X509_KEY_CERT_SIGN=1 ;;
        2.5.29.37)
          __CRYPTO_X509_HAS_EKU=1
          __crypto_x509_der_read val 0 tag off len next || return 1; ((tag==48)) || return 1
          local -a eku_seq=("${val[@]:$off:$len}") eku_oid=()
          q=0
          while ((q<${#eku_seq[@]})); do
            __crypto_x509_der_read eku_seq "$q" tag off len next || return 1; ((tag==6)) || return 1
            __crypto_x509_oid_text eku_seq "$off" "$len" oid || return 1
            [[ $oid == 1.3.6.1.5.5.7.3.1 ]] && __CRYPTO_X509_SERVER_AUTH=1
            q=$next
          done ;;
        *) ((is_critical==0)) || { X509_ERROR="unsupported critical certificate extension $oid"; return 1; } ;;
      esac
    done
  fi
  X509_ERROR=
}

__crypto_x509_sha256_bytes() { # BYTES OUT
  local -n _sh_in=$1 _sh_out=$2
  crypto.hash.sha256 _sh_in _sh_out
}

__crypto_x509_rsa_public_op() { # N E SIGNATURE_BYTES OUT_BYTES
  local -n _rpo_n=$1 _rpo_e=$2 _rpo_sig=$3 _rpo_out=$4
  local limbs=${#_rpo_n[@]}
  local -a n=("${_rpo_n[@]}") e=("${_rpo_e[@]}") sig=("${_rpo_sig[@]}") base=() result=()
  __crypto_x509_bn_from_bytes sig base "$limbs" || return 1
  __crypto_x509_bn_pow_public base e n result || return 1
  local top=${_rpo_n[${#_rpo_n[@]}-1]} bits=0 i width
  while ((top)); do bits=$((bits+1)); top=$((top>>1)); done
  width=$(( ((${#_rpo_n[@]}-1)*26+bits+7)/8 ))
  while ((${#result[@]}>width)); do result=("${result[@]:1}"); done
  while ((${#result[@]}<width)); do result=(0 "${result[@]}"); done
  _rpo_out=("${result[@]}")
}

__crypto_x509_rsa_verify_pkcs1_sha256() { # N E SIGNATURE DIGEST
  local -n _rp_n=$1 _rp_e=$2 _rp_sig=$3 _rp_hash=$4
  local -a em=() expected=() prefix=() result=()
  local i ff_count
  __crypto_x509_rsa_public_op _rp_n _rp_e _rp_sig em || return 1
  (( ${#em[@]} >= 62 && em[0]==0 && em[1]==1 )) || return 1
  local -a der_prefix=(48 49 48 13 6 9 96 134 72 1 101 3 4 2 1 5 0 4 32)
  ff_count=$(( ${#em[@]} - ${#der_prefix[@]} - ${#_rp_hash[@]} - 3 ))
  ((ff_count>=8)) || return 1
  ((em[0]==0 && em[1]==1)) || return 1
  for ((i=2;i<2+ff_count;i++)); do ((em[i]==255)) || return 1; done
  ((em[2+ff_count]==0)) || return 1
  expected=("${der_prefix[@]}" "${_rp_hash[@]}")
  local -a tail=("${em[@]:$((3+ff_count))}")
  data.bytes.eq_fast expected tail
}

__crypto_x509_mgf1_sha256() { # SEED LENGTH OUT
  local -n _mg_seed=$1 _mg_out=$3
  local needed=$2 counter i take
  local -a block=() msg=() digest=()
  _mg_out=(); counter=0
  while ((${#_mg_out[@]}<needed)); do
    msg=("${_mg_seed[@]}" $(((counter>>24)&255)) $(((counter>>16)&255)) $(((counter>>8)&255)) $((counter&255)))
    crypto.hash.sha256 msg digest
    take=${#digest[@]}; (( ${#_mg_out[@]}+take>needed )) && take=$((needed-${#_mg_out[@]}))
    _mg_out+=("${digest[@]:0:take}"); counter=$((counter+1))
  done
}

__crypto_x509_mod_activate() { # MODULUS
  local -n _ma_mod=$1
  __crypto_x509_mont_setup _ma_mod __CRYPTO_X509_MOD_N0 __CRYPTO_X509_MOD_R __CRYPTO_X509_MOD_R2 || return 1
  __CRYPTO_X509_MODULUS=("${_ma_mod[@]}")
  __CRYPTO_X509_MOD_LIMBS=${#_ma_mod[@]}
  __CRYPTO_X509_MOD_ONE=(); for ((i=0;i<__CRYPTO_X509_MOD_LIMBS;i++)); do __CRYPTO_X509_MOD_ONE+=(0); done; __CRYPTO_X509_MOD_ONE[0]=1
}

__crypto_x509_mod_add_mont() { # A B OUT
  __crypto_x509_bn_add "$1" "$2" __CRYPTO_X509_MODULUS "$3"
}
__crypto_x509_mod_sub_mont() { # A B OUT
  __crypto_x509_bn_sub "$1" "$2" __CRYPTO_X509_MODULUS "$3"
}

__crypto_x509_mod_to_mont() { # NORMAL OUT
  __crypto_x509_mont_mul "$1" __CRYPTO_X509_MOD_R2 __CRYPTO_X509_MODULUS "$__CRYPTO_X509_MOD_N0" "$2"
}
__crypto_x509_mod_from_mont() { # MONT OUT
  __crypto_x509_mont_mul "$1" __CRYPTO_X509_MOD_ONE __CRYPTO_X509_MODULUS "$__CRYPTO_X509_MOD_N0" "$2"
}
__crypto_x509_mod_mul_mont() { # A B OUT
  __crypto_x509_mont_mul "$1" "$2" __CRYPTO_X509_MODULUS "$__CRYPTO_X509_MOD_N0" "$3"
}
__crypto_x509_mod_exp_mont() { # BASE_MONT EXPONENT_BYTES OUT_MONT
  local -n _me_base=$1 _me_exp=$2 _me_out=$3
  local i bit
  local -a acc=("${__CRYPTO_X509_MOD_R[@]}") tmp=()
  for ((i=0;i<${#_me_exp[@]};i++)); do
    for ((bit=7;bit>=0;bit--)); do
      __crypto_x509_mod_mul_mont acc acc tmp; acc=("${tmp[@]}")
      if (((_me_exp[i]>>bit)&1)); then __crypto_x509_mod_mul_mont acc _me_base tmp; acc=("${tmp[@]}"); fi
    done
  done
  _me_out=("${acc[@]}")
}

__crypto_x509_int_to_bytes() { # LIMBS OUT WIDTH
  __crypto_x509_ff_to_bytes "$1" 26 "$3" "$2"
}

__crypto_x509_mod_inverse_exp() { # MODULUS OUT_EXPONENT_BYTES
  local -n _iv_mod=$1 _iv_exp=$2
  local -a minus_two=() bytes=()
  local i borrow=2 v bits=0 top
  minus_two=("${_iv_mod[@]}")
  for ((i=0;i<${#minus_two[@]};i++)); do v=$((minus_two[i]-borrow)); if ((v<0)); then minus_two[i]=$((v+__CRYPTO_X509_RADIX)); borrow=1; else minus_two[i]=$v; borrow=0; break; fi; done
  top=${minus_two[${#minus_two[@]}-1]}; while ((top)); do bits=$((bits+1)); top=$((top>>1)); done
  __crypto_x509_int_to_bytes minus_two bytes $((((${#minus_two[@]}-1)*26+bits+7)/8))
  _iv_exp=("${bytes[@]}")
}

# P-256 affine inputs and Jacobian outputs use Montgomery-domain coordinates.
__crypto_x509_p256_double() { # X Y Z OUT_X OUT_Y OUT_Z
  local -n _pd_x=$1 _pd_y=$2 _pd_z=$3 _pd_ox=$4 _pd_oy=$5 _pd_oz=$6
  local -a delta gamma beta alpha t1 t2 x3 y3 z3 c8 c4
  local -a one=("${__CRYPTO_X509_MOD_ONE[@]}")
  local -a p256_b=("${__CRYPTO_X509_P256_B[@]}")
  local -a zero=(); for ((i=0;i<__CRYPTO_X509_MOD_LIMBS;i++)); do zero+=(0); done
  __crypto_x509_mod_mul_mont _pd_z _pd_z delta
  __crypto_x509_mod_mul_mont _pd_y _pd_y gamma
  __crypto_x509_mod_mul_mont _pd_x gamma beta
  __crypto_x509_mod_sub_mont _pd_x delta t1
  __crypto_x509_mod_add_mont _pd_x delta t2
  __crypto_x509_mod_mul_mont t1 t2 alpha
  __crypto_x509_mod_add_mont alpha alpha t1; __crypto_x509_mod_add_mont t1 alpha alpha
  __crypto_x509_mod_mul_mont alpha alpha x3
  __crypto_x509_mod_add_mont beta beta t1; __crypto_x509_mod_add_mont t1 t1 t2
  __crypto_x509_mod_add_mont t2 t2 t2
  __crypto_x509_mod_sub_mont x3 t2 x3
  __crypto_x509_mod_add_mont _pd_y _pd_z t1; __crypto_x509_mod_mul_mont t1 t1 z3
  __crypto_x509_mod_sub_mont z3 gamma z3; __crypto_x509_mod_sub_mont z3 delta z3
  __crypto_x509_mod_add_mont beta beta t1; __crypto_x509_mod_add_mont t1 t1 t2
  __crypto_x509_mod_sub_mont t2 x3 t2; __crypto_x509_mod_mul_mont alpha t2 y3
  __crypto_x509_mod_mul_mont gamma gamma c8
  for ((i=0;i<3;i++)); do __crypto_x509_mod_add_mont c8 c8 t1; c8=("${t1[@]}"); done
  __crypto_x509_mod_sub_mont y3 c8 y3
  _pd_ox=("${x3[@]}"); _pd_oy=("${y3[@]}"); _pd_oz=("${z3[@]}")
}

__crypto_x509_p256_add_affine() { # X Y Z QX QY OUT_X OUT_Y OUT_Z
  local -n _pa_x=$1 _pa_y=$2 _pa_z=$3 _pa_qx=$4 _pa_qy=$5 _pa_ox=$6 _pa_oy=$7 _pa_oz=$8
  local -a z2 z3 u2 s2 h hh four_hh j r v x3 y3 z3out t1 t2 t3
  __crypto_x509_mod_mul_mont _pa_z _pa_z z2
  __crypto_x509_mod_mul_mont z2 _pa_z z3
  __crypto_x509_mod_mul_mont _pa_qx z2 u2
  __crypto_x509_mod_mul_mont _pa_qy z3 s2
  __crypto_x509_mod_sub_mont u2 _pa_x h
  __crypto_x509_mod_sub_mont s2 _pa_y r
  if __crypto_x509_bn_is_zero h; then
    if __crypto_x509_bn_is_zero r; then
      __crypto_x509_p256_double _pa_x _pa_y _pa_z _pa_ox _pa_oy _pa_oz
    else
      _pa_ox=(); _pa_oy=(); _pa_oz=()
    fi
    return 0
  fi
  __crypto_x509_mod_mul_mont h h hh
  __crypto_x509_mod_add_mont hh hh four_hh; __crypto_x509_mod_add_mont four_hh four_hh four_hh
  __crypto_x509_mod_mul_mont h four_hh j
  __crypto_x509_mod_add_mont r r r
  __crypto_x509_mod_mul_mont _pa_x four_hh v
  __crypto_x509_mod_mul_mont r r x3
  __crypto_x509_mod_sub_mont x3 j x3
  __crypto_x509_mod_add_mont v v t1; __crypto_x509_mod_sub_mont x3 t1 x3
  __crypto_x509_mod_sub_mont v x3 t1; __crypto_x509_mod_mul_mont r t1 y3
  __crypto_x509_mod_mul_mont _pa_y j t2; __crypto_x509_mod_add_mont t2 t2 t2; __crypto_x509_mod_sub_mont y3 t2 y3
  __crypto_x509_mod_add_mont _pa_z h t1; __crypto_x509_mod_mul_mont t1 t1 z3out
  __crypto_x509_mod_sub_mont z3out z2 z3out; __crypto_x509_mod_sub_mont z3out hh z3out
  _pa_ox=("${x3[@]}"); _pa_oy=("${y3[@]}"); _pa_oz=("${z3out[@]}")
}

__crypto_x509_p256_scalar_mul() { # SCALAR_BYTES GX_MONT GY_MONT OUT_X OUT_Y OUT_Z
  local -n _sm_k=$1 _sm_gx=$2 _sm_gy=$3 _sm_ox=$4 _sm_oy=$5 _sm_oz=$6
  local bit byte_index bit_index i
  local -a x=() y=() z=() tx=() ty=() tz=()
  for ((bit=0;bit<${#_sm_k[@]}*8;bit++)); do
    if ((${#z[@]})); then __crypto_x509_p256_double x y z tx ty tz; x=("${tx[@]}"); y=("${ty[@]}"); z=("${tz[@]}"); fi
    byte_index=$((bit/8)); bit_index=$((7-(bit%8)))
    if (((_sm_k[byte_index]>>bit_index)&1)); then
      if ((${#z[@]})); then __crypto_x509_p256_add_affine x y z _sm_gx _sm_gy tx ty tz; x=("${tx[@]}"); y=("${ty[@]}"); z=("${tz[@]}")
      else x=("${_sm_gx[@]}"); y=("${_sm_gy[@]}"); z=("${__CRYPTO_X509_MOD_R[@]}"); fi
    fi
  done
  _sm_ox=("${x[@]}"); _sm_oy=("${y[@]}"); _sm_oz=("${z[@]}")
}

# Compute U1*G + U2*Q with Shamir's trick. The previous implementation ran
# two independent 256/384-bit scalar multiplications. Sharing the doublings
# matters in Bash, where each field operation is relatively expensive.
__crypto_x509_bytes_naf() { # SCALAR_BYTES OUT_DIGITS (LSB first; digits -1, 0, 1)
  local -n _naf_in=$1 _naf_out=$2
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
}

__crypto_x509_p256_jacobian_to_affine() { # X_M Y_M Z_M OUT_X_M OUT_Y_M
  local -n _ja_x=$1 _ja_y=$2 _ja_z=$3 _ja_outx=$4 _ja_outy=$5
  local -a _ja_z_normal=() _ja_inv_normal=() _ja_inv=() _ja_inv2=() _ja_inv3=()
  __crypto_x509_mod_from_mont _ja_z _ja_z_normal
  __crypto_x509_bn_mod_inverse_binary _ja_z_normal __CRYPTO_X509_MODULUS _ja_inv_normal || return 1
  __crypto_x509_mod_to_mont _ja_inv_normal _ja_inv
  __crypto_x509_mod_mul_mont _ja_inv _ja_inv _ja_inv2
  __crypto_x509_mod_mul_mont _ja_inv2 _ja_inv _ja_inv3
  __crypto_x509_mod_mul_mont _ja_x _ja_inv2 _ja_outx
  __crypto_x509_mod_mul_mont _ja_y _ja_inv3 _ja_outy
}

__crypto_x509_p256_jacobian_pair_to_affine() { # X1_M Y1_M Z_M X2_M Y2_M OUT_X1_M OUT_Y1_M OUT_X2_M OUT_Y2_M
  local -n _jp_x1=$1 _jp_y1=$2 _jp_z=$3 _jp_x2=$4 _jp_y2=$5 _jp_ox1=$6 _jp_oy1=$7 _jp_ox2=$8 _jp_oy2=$9
  local -a _jp_z_normal=() _jp_inv_normal=() _jp_inv=() _jp_inv2=() _jp_inv3=()
  __crypto_x509_mod_from_mont _jp_z _jp_z_normal
  __crypto_x509_bn_mod_inverse_binary _jp_z_normal __CRYPTO_X509_MODULUS _jp_inv_normal || return 1
  __crypto_x509_mod_to_mont _jp_inv_normal _jp_inv
  __crypto_x509_mod_mul_mont _jp_inv _jp_inv _jp_inv2
  __crypto_x509_mod_mul_mont _jp_inv2 _jp_inv _jp_inv3
  __crypto_x509_mod_mul_mont _jp_x1 _jp_inv2 _jp_ox1
  __crypto_x509_mod_mul_mont _jp_y1 _jp_inv3 _jp_oy1
  __crypto_x509_mod_mul_mont _jp_x2 _jp_inv2 _jp_ox2
  __crypto_x509_mod_mul_mont _jp_y2 _jp_inv3 _jp_oy2
}

# Use joint signed-digit multiplication: one point doubling per bit, with
# sparse signed additions and precomputed G+Q/G-Q for paired nonzero digits.
__crypto_x509_p256_joint_mul_gq() { # U1_BYTES U2_BYTES GX_M GY_M QX_M QY_M OUT_X_M OUT_Z_M
  local -n _jm_u1=$1 _jm_u2=$2 _jm_gx=$3 _jm_gy=$4 _jm_qx=$5 _jm_qy=$6 _jm_outx=$7 _jm_outz=$8
  local _jm_i _jm_top _jm_d1 _jm_d2 _jm_slot
  local -a _jm_n1=() _jm_n2=() _jm_neg_gy=() _jm_neg_qy=() _jm_sumx=() _jm_sumy=() _jm_sumz=()
  local -a _jm_diffx=() _jm_diffy=() _jm_diffz=() _jm_neg_sumy=() _jm_neg_diffy=() _jm_zero=()
  local -a _jm_tx=() _jm_ty=() _jm_tz=() _jm_sumax=() _jm_sumay=() _jm_diffax=() _jm_diffay=()
  local -a _jm_x=() _jm_y=() _jm_z=() _jm_addx=() _jm_addy=()
  __crypto_x509_bytes_naf _jm_u1 _jm_n1; __crypto_x509_bytes_naf _jm_u2 _jm_n2
  _jm_top=${#_jm_n1[@]}; ((${#_jm_n2[@]}>_jm_top)) && _jm_top=${#_jm_n2[@]}
  for ((_jm_i=0;_jm_i<__CRYPTO_X509_MOD_LIMBS;_jm_i++)); do _jm_zero+=(0); done
  __crypto_x509_mod_sub_mont _jm_zero _jm_gy _jm_neg_gy
  __crypto_x509_mod_sub_mont _jm_zero _jm_qy _jm_neg_qy

  # G+Q
  _jm_sumx=("${_jm_gx[@]}"); _jm_sumy=("${_jm_gy[@]}"); _jm_sumz=("${__CRYPTO_X509_MOD_R[@]}")
  __crypto_x509_p256_add_affine _jm_sumx _jm_sumy _jm_sumz _jm_qx _jm_qy _jm_tx _jm_ty _jm_tz
  _jm_sumx=("${_jm_tx[@]}"); _jm_sumy=("${_jm_ty[@]}"); _jm_sumz=("${_jm_tz[@]}")

  # G-Q
  _jm_diffx=("${_jm_gx[@]}"); _jm_diffy=("${_jm_gy[@]}"); _jm_diffz=("${__CRYPTO_X509_MOD_R[@]}")
  __crypto_x509_p256_add_affine _jm_diffx _jm_diffy _jm_diffz _jm_qx _jm_neg_qy _jm_tx _jm_ty _jm_tz
  _jm_diffx=("${_jm_tx[@]}"); _jm_diffy=("${_jm_ty[@]}"); _jm_diffz=("${_jm_tz[@]}")
  if ((${#_jm_sumz[@]} && ${#_jm_diffz[@]})) && __crypto_x509_limbs_eq _jm_sumz _jm_diffz; then
    __crypto_x509_p256_jacobian_pair_to_affine _jm_sumx _jm_sumy _jm_sumz _jm_diffx _jm_diffy _jm_sumax _jm_sumay _jm_diffax _jm_diffay || return 1
  else
    if ((${#_jm_sumz[@]})); then __crypto_x509_p256_jacobian_to_affine _jm_sumx _jm_sumy _jm_sumz _jm_sumax _jm_sumay; fi
    if ((${#_jm_diffz[@]})); then __crypto_x509_p256_jacobian_to_affine _jm_diffx _jm_diffy _jm_diffz _jm_diffax _jm_diffay; fi
  fi
  __crypto_x509_mod_sub_mont _jm_zero _jm_sumay _jm_neg_sumy
  __crypto_x509_mod_sub_mont _jm_zero _jm_diffay _jm_neg_diffy

  for ((_jm_i=_jm_top-1;_jm_i>=0;_jm_i--)); do
    if ((${#_jm_z[@]})); then
      __crypto_x509_p256_double _jm_x _jm_y _jm_z _jm_tx _jm_ty _jm_tz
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
      __crypto_x509_p256_add_affine _jm_x _jm_y _jm_z _jm_addx _jm_addy _jm_tx _jm_ty _jm_tz
      _jm_x=("${_jm_tx[@]}"); _jm_y=("${_jm_ty[@]}"); _jm_z=("${_jm_tz[@]}")
    else
      _jm_x=("${_jm_addx[@]}"); _jm_y=("${_jm_addy[@]}"); _jm_z=("${__CRYPTO_X509_MOD_R[@]}")
    fi
  done
  ((${#_jm_z[@]})) || return 1
  _jm_outx=("${_jm_x[@]}"); _jm_outz=("${_jm_z[@]}")
}

# ECDSA only needs x(R) modulo the group order. Avoid a field inversion by
# checking X == (r or r+n) * Z^2 in Jacobian coordinates.
__crypto_x509_p256_projective_x_matches_r() { # X_M Z_M R N P
  local -n _pm_x=$1 _pm_z=$2 _pm_r=$3 _pm_n=$4 _pm_p=$5
  local cmp i v carry=0
  local -a z2=() rmont=() candidate=() pminusn=() rplusn=() rplusn_m=()
  __crypto_x509_mod_mul_mont _pm_z _pm_z z2
  __crypto_x509_mod_to_mont _pm_r rmont
  __crypto_x509_mod_mul_mont rmont z2 candidate
  __crypto_x509_limbs_eq _pm_x candidate && return 0
  __crypto_x509_bn_sub _pm_p _pm_n _pm_p pminusn
  __crypto_x509_bn_compare _pm_r pminusn cmp
  ((cmp<0)) || return 1
  # r+n is now known to be less than p, so modular addition is ordinary add.
  __crypto_x509_bn_add _pm_r _pm_n _pm_p rplusn
  __crypto_x509_mod_to_mont rplusn rplusn_m
  __crypto_x509_mod_mul_mont rplusn_m z2 candidate
  __crypto_x509_limbs_eq _pm_x candidate
}

# The checks proper are __crypto_x509_ecdsa_fast (below); these two "_slow" functions are the original
# array code, used only when the fast code meets an exceptional case of the point arithmetic.
__crypto_x509_ecdsa_verify_p256_sha256() { # QX_BYTES QY_BYTES SIGNATURE_BYTES MESSAGE_HASH
  __crypto_x509_ecdsa_fast "$@"
  case $? in 0) return 0 ;; 2) __crypto_x509_ecdsa_verify_p256_sha256_slow "$@" ;; *) return 1 ;; esac
}
__crypto_x509_ecdsa_verify() { # QX_BYTES QY_BYTES SIGNATURE_BYTES MESSAGE_HASH
  __crypto_x509_ecdsa_fast "$@"
  case $? in 0) return 0 ;; 2) __crypto_x509_ecdsa_verify_slow "$@" ;; *) return 1 ;; esac
}

__crypto_x509_ecdsa_verify_p256_sha256_slow() { # QX_BYTES QY_BYTES SIGNATURE_BYTES MESSAGE_HASH
  local -n _ev_qx_bytes=$1 _ev_qy_bytes=$2 _ev_sig=$3 _ev_hash=$4
  local tag off len next t1 t2 scheme i
  local -a sigseq=() sbytes=() rbytes=() tbsig=() hashbytes=() orderbytes=() pbytes=()
  local -a order=() prime=() r=() s=() z=() sinv=() rr ss ww zz u1 u2 u1bytes u2bytes
  local -a gx gy gx_limbs gy_limbs qx_limbs qy_limbs gx_m gy_m qx_m qy_m x1 y1 z1 x2 y2 z2 sumx sumy sumz zinv zinv2 affine_x affine_y
  local -a xbase=() ybase=() p256rminus2=()
  __crypto_x509_der_read _ev_sig 0 tag off len next || return 1; ((tag==48 && next==${#_ev_sig[@]})) || return 1
  sigseq=("${_ev_sig[@]:$off:$len}")
  __crypto_x509_der_read sigseq 0 tag off len next || return 1; ((tag==2)) || return 1
  rbytes=("${sigseq[@]:$off:$len}"); [[ ${rbytes[0]} == 0 ]] && rbytes=("${rbytes[@]:1}")
  __crypto_x509_der_read sigseq "$next" tag off len next || return 1; ((tag==2)) || return 1
  sbytes=("${sigseq[@]:$off:$len}"); [[ ${sbytes[0]} == 0 ]] && sbytes=("${sbytes[@]:1}")
  local order_hex=ffffffff00000000ffffffffffffffffbce6faada7179e84f3b9cac2fc632551
  local prime_hex=ffffffff00000001000000000000000000000000ffffffffffffffffffffffff
  data.bytes.fromhex "$order_hex" orderbytes; data.bytes.fromhex "$prime_hex" pbytes
  __crypto_x509_bn_from_bytes orderbytes order 10 || return 1
  __crypto_x509_bn_from_bytes pbytes prime 10 || return 1
  __crypto_x509_bn_from_bytes rbytes r 10 || return 1; __crypto_x509_bn_from_bytes sbytes s 10 || return 1
  __crypto_x509_bn_compare r order t1; ((t1<0)) || return 1
  __crypto_x509_bn_compare s order t1; ((t1<0)) || return 1
  __crypto_x509_bn_from_bytes "$4" z 10 || return 1
  __crypto_x509_mod_activate order || return 1
  __crypto_x509_bn_mod_inverse_binary s order sinv || return 1
  __crypto_x509_mod_to_mont sinv ww
  __crypto_x509_mod_to_mont z zz; __crypto_x509_mod_to_mont r rr
  __crypto_x509_mod_mul_mont zz ww u1; __crypto_x509_mod_mul_mont rr ww u2
  __crypto_x509_mod_from_mont u1 u1; __crypto_x509_mod_from_mont u2 u2
  __crypto_x509_int_to_bytes u1 u1bytes 32; __crypto_x509_int_to_bytes u2 u2bytes 32
  data.bytes.fromhex 6b17d1f2e12c4247f8bce6e563a440f277037d812deb33a0f4a13945d898c296 gx
  data.bytes.fromhex 4fe342e2fe1a7f9b8ee7eb4a7c0f9e162bce33576b315ececbb6406837bf51f5 gy
  local -a bbytes=()
  data.bytes.fromhex 5ac635d8aa3a93e7b3ebbd55769886bc651d06b0cc53b0f63bce3c3e27d2604b bbytes
  __crypto_x509_bn_from_bytes "$1" qx_limbs 10 || return 1; __crypto_x509_bn_from_bytes "$2" qy_limbs 10 || return 1
  __crypto_x509_bn_from_bytes gx gx_limbs 10 || return 1; __crypto_x509_bn_from_bytes gy gy_limbs 10 || return 1
  __crypto_x509_mod_activate prime || return 1
  __crypto_x509_mod_to_mont gx_limbs gx_m; __crypto_x509_mod_to_mont gy_limbs gy_m; __crypto_x509_mod_to_mont qx_limbs qx_m; __crypto_x509_mod_to_mont qy_limbs qy_m
  # Check that the public point is on P-256.
  local -a lhs rhs x2m x3m three_x b_m t
  __crypto_x509_mod_mul_mont qy_m qy_m lhs
  __crypto_x509_mod_mul_mont qx_m qx_m x2m; __crypto_x509_mod_mul_mont x2m qx_m x3m
  __crypto_x509_mod_add_mont qx_m qx_m t; __crypto_x509_mod_add_mont t qx_m three_x
  __crypto_x509_mod_sub_mont x3m three_x rhs
  __crypto_x509_bn_from_bytes bbytes b_m 10; __crypto_x509_mod_to_mont b_m b_m
  __crypto_x509_mod_add_mont rhs b_m rhs
  __crypto_x509_limbs_eq lhs rhs || return 1
  local -a point_x_m=() point_z_m=()
  __crypto_x509_p256_joint_mul_gq u1bytes u2bytes gx_m gy_m qx_m qy_m point_x_m point_z_m || return 1
  __crypto_x509_p256_projective_x_matches_r point_x_m point_z_m r order prime
}

__crypto_x509_ecdsa_verify_slow() { # QX_BYTES QY_BYTES SIGNATURE_BYTES MESSAGE_HASH
  local -n _ev_qx_bytes=$1 _ev_qy_bytes=$2 _ev_sig=$3 _ev_hash=$4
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
  __crypto_x509_der_read _ev_sig 0 tag off len next || return 1; ((tag==48 && next==${#_ev_sig[@]})) || return 1
  sigseq=("${_ev_sig[@]:$off:$len}")
  __crypto_x509_der_read sigseq 0 tag off len next || return 1; ((tag==2)) || return 1
  rbytes=("${sigseq[@]:$off:$len}"); [[ ${rbytes[0]} == 0 ]] && rbytes=("${rbytes[@]:1}")
  __crypto_x509_der_read sigseq "$next" tag off len next || return 1; ((tag==2)) || return 1
  sbytes=("${sigseq[@]:$off:$len}"); [[ ${sbytes[0]} == 0 ]] && sbytes=("${sbytes[@]:1}")
  data.bytes.fromhex "$order_hex" orderbytes; data.bytes.fromhex "$prime_hex" pbytes
  __crypto_x509_bn_from_bytes orderbytes order "$limbs" || return 1
  __crypto_x509_bn_from_bytes pbytes prime "$limbs" || return 1
  __crypto_x509_bn_from_bytes rbytes r "$limbs" || return 1; __crypto_x509_bn_from_bytes sbytes s "$limbs" || return 1
  __crypto_x509_bn_compare r order t1; ((t1<0)) || return 1
  __crypto_x509_bn_compare s order t1; ((t1<0)) || return 1
  hashbytes=("${_ev_hash[@]:0:width}")
  __crypto_x509_bn_from_bytes hashbytes z "$limbs" || return 1
  __crypto_x509_bn_compare z order t1; ((t1<0)) || __crypto_x509_bn_sub z order order z
  __crypto_x509_mod_activate order || return 1
  __crypto_x509_bn_mod_inverse_binary s order sinv || return 1
  __crypto_x509_mod_to_mont sinv ww
  __crypto_x509_mod_to_mont z zz; __crypto_x509_mod_to_mont r rr
  __crypto_x509_mod_mul_mont zz ww u1; __crypto_x509_mod_mul_mont rr ww u2
  __crypto_x509_mod_from_mont u1 u1; __crypto_x509_mod_from_mont u2 u2
  __crypto_x509_int_to_bytes u1 u1bytes "$width"; __crypto_x509_int_to_bytes u2 u2bytes "$width"
  data.bytes.fromhex "$gx_hex" gx; data.bytes.fromhex "$gy_hex" gy; data.bytes.fromhex "$b_hex" bbytes
  __crypto_x509_bn_from_bytes "$1" qx_limbs "$limbs" || return 1; __crypto_x509_bn_from_bytes "$2" qy_limbs "$limbs" || return 1
  __crypto_x509_bn_from_bytes gx gx_limbs "$limbs" || return 1; __crypto_x509_bn_from_bytes gy gy_limbs "$limbs" || return 1
  __crypto_x509_mod_activate prime || return 1
  __crypto_x509_mod_to_mont gx_limbs gx_m; __crypto_x509_mod_to_mont gy_limbs gy_m; __crypto_x509_mod_to_mont qx_limbs qx_m; __crypto_x509_mod_to_mont qy_limbs qy_m
  # Check that the public point is on P-256 or P-384 (both have a=-3).
  local -a lhs rhs x2m x3m three_x b_m t
  __crypto_x509_mod_mul_mont qy_m qy_m lhs
  __crypto_x509_mod_mul_mont qx_m qx_m x2m; __crypto_x509_mod_mul_mont x2m qx_m x3m
  __crypto_x509_mod_add_mont qx_m qx_m t; __crypto_x509_mod_add_mont t qx_m three_x
  __crypto_x509_mod_sub_mont x3m three_x rhs
  __crypto_x509_bn_from_bytes bbytes b_m "$limbs"; __crypto_x509_mod_to_mont b_m b_m
  __crypto_x509_mod_add_mont rhs b_m rhs
  __crypto_x509_limbs_eq lhs rhs || return 1
  local -a point_x_m=() point_z_m=()
  __crypto_x509_p256_joint_mul_gq u1bytes u2bytes gx_m gy_m qx_m qy_m point_x_m point_z_m || return 1
  __crypto_x509_p256_projective_x_matches_r point_x_m point_z_m r order prime
}

__crypto_x509_rsa_verify_pss_sha256() { # N E SIGNATURE MESSAGE_HASH
  local -n _ps_n=$1 _ps_e=$2 _ps_sig=$3 _ps_mhash=$4
  local -a em=() masked=() mask=() db=() salt=() h=() mprime=() check=()
  local top=${_ps_n[${#_ps_n[@]}-1]} nbits=0 em_bits em_len=${#_ps_sig[@]} db_len h_len=32 unused i
  while ((top)); do nbits=$((nbits+1)); top=$((top>>1)); done
  em_bits=$(((${#_ps_n[@]}-1)*26+nbits-1))
  __crypto_x509_rsa_public_op _ps_n _ps_e _ps_sig em || return 1
  em_len=${#em[@]}; db_len=$((em_len-h_len-1))
  ((db_len>=33 && em[em_len-1]==188)) || return 1
  h=("${em[@]:db_len:h_len}"); masked=("${em[@]:0:db_len}")
  __crypto_x509_mgf1_sha256 h "$db_len" mask || return 1
  db=(); for ((i=0;i<db_len;i++)); do db+=("$((masked[i]^mask[i]))"); done
  unused=$((8*em_len-em_bits)); ((unused==0)) || db[0]=$((db[0] & (255 >> unused)))
  ((unused==0 || (masked[0] >> (8-unused))==0)) || return 1
  i=0; while ((i<db_len-33 && db[i]==0)); do i=$((i+1)); done
  ((i==db_len-33 && db[i]==1)) || return 1
  salt=("${db[@]:$((i+1))}")
  (( ${#salt[@]}==32 )) || return 1
  mprime=(0 0 0 0 0 0 0 0 "${_ps_mhash[@]}" "${salt[@]}")
  crypto.hash.sha256 mprime check
  data.bytes.eq_fast h check
}

# __crypto_x509_limbs_eq A B   status 0 when the arrays of limbs A and B are equal.  Limbs are above
# 255, so this is not data.bytes.eq; the values are public (points and signatures being checked),
# so the comparison need not take constant time: one string comparison, lengths first.
__crypto_x509_limbs_eq() {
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

# __crypto_x509_ff_gen MOD N B OUT_MUL OUT_SQR [F G H]   templates for H = F*G/R and H = F*F/R mod MOD
# (MOD: limbs of B bits, lowest first, odd; missing high limbs are zero.  Any digits that add up
# to the modulus will do, negative ones too: see __crypto_x509_ec_init).  With F, G and H given,
# the text is written for those variable prefixes at once: replacing the placeholders in a
# template of an RSA modulus's size (100 KB and more) would take longer than the arithmetic.
__crypto_x509_ff_gen() {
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

# __crypto_x509_ff_op VAR TEMPLATE H [F [G]]   append TEMPLATE, specialised, and a comma to VAR
__crypto_x509_ff_op() {
  local -n _fo_e=$1
  local _fo_s=${2//H/$3}
  _fo_s=${_fo_s//F/${4:-}}
  _fo_e+=${_fo_s//G/${5:-}},
}

# __crypto_x509_ff_lin VAR MOD N B H EXPR K   append  H = EXPR + K*MOD, carried.  EXPR is written for one
# limb, with # for the limb number ("_ex#-_ed#"); it must be positive as a whole number once
# K*MOD is added (single limbs may go negative on the way: the carry is a floor).
__crypto_x509_ff_lin() {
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

# __crypto_x509_ff_zt VAR MULTEMPLATE MOD N SRC ONE TMP   append  _zt = (SRC is 0 mod MOD).  SRC/R is
# computed into TMP (ONE holds the plain number 1): that is fully reduced except that it may be
# MOD itself, so it is compared with 0 and with MOD.
__crypto_x509_ff_zt() {
  local -n _fz_e=$1 _fz_m=$3
  local -i _fz_n=$4 _fz_i
  local _fz_a= _fz_b=
  __crypto_x509_ff_op "$1" "$2" "$7" "$5" "$6"
  for ((_fz_i = 0; _fz_i < _fz_n; _fz_i++)); do _fz_a+="|$7$_fz_i" _fz_b+="&&$7$_fz_i==${_fz_m[_fz_i]:-0}"; done
  _fz_e+="_zt=(${_fz_a#|})==0||(${_fz_b#&&}),"
}

# __crypto_x509_ff_from_bytes BYTES B N OUT   big-endian bytes -> N limbs of B bits; status 1 when the
# number does not fit
__crypto_x509_ff_from_bytes() {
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

# __crypto_x509_ff_to_bytes LIMBS B WIDTH OUT   limbs (each below 2^B) -> WIDTH big-endian bytes
__crypto_x509_ff_to_bytes() {
  local -n _tb_in=$1 _tb_out=$4
  local -i _tb_b=$2 _tb_i _tb_j=0 _tb_acc=0 _tb_bits=0 _tb_cnt=${#_tb_in[@]}
  local -a _tb_r=()
  for ((_tb_i = $3 - 1; _tb_i >= 0; _tb_i--)); do
    ((_tb_bits < 8 && _tb_j < _tb_cnt ? (_tb_acc |= _tb_in[_tb_j++] << _tb_bits, _tb_bits += _tb_b) : 1,
      _tb_r[_tb_i] = _tb_acc & 255, _tb_acc >>= 8, _tb_bits -= 8, 1))
  done
  _tb_out=("${_tb_r[@]}")
}

# __crypto_x509_ff_load PREFIX ARRAY N / __crypto_x509_ff_store PREFIX N ARRAY   limbs between an array and the
# caller's scalar variables PREFIX0..
__crypto_x509_ff_load() {
  local -n _ld_a=$2
  local -i _ld_i
  for ((_ld_i = 0; _ld_i < $3; _ld_i++)); do printf -v "$1$_ld_i" %d "${_ld_a[_ld_i]:-0}"; done
}
__crypto_x509_ff_store() {
  local -n _st_a=$3
  local -i _st_i
  local _st_v
  _st_a=()
  for ((_st_i = 0; _st_i < $2; _st_i++)); do _st_v=$1$_st_i; _st_a+=("${!_st_v}"); done
}

# __crypto_x509_ff_cmp A B   limb arrays of the same length, fully carried: status 0 when A < B
__crypto_x509_ff_less() {
  local -n _fc_a=$1 _fc_b=$2
  local -i _fc_i
  for ((_fc_i = ${#_fc_a[@]} - 1; _fc_i >= 0; _fc_i--)); do
    ((_fc_a[_fc_i] < _fc_b[_fc_i])) && return 0
    ((_fc_a[_fc_i] > _fc_b[_fc_i])) && return 1
  done
  return 1
}

# __crypto_x509_ff_r2 MOD N B SQR_EXPR MUL_EXPR ACC BASE OUT_RM
# Leaves R^2 mod MOD (lazy) in the caller's scalars ACC0.., and R mod MOD (reduced) in the array
# OUT_RM.  SQR_EXPR and MUL_EXPR are the names of variables holding the expressions
# "ACC = ACC^2" and "ACC = ACC*BASE" for this modulus.
#   R mod m: 2^L - m for L the bit length of m, doubled mod m up to 2^(B*N);
#   R^2 mod m: (2R)^(B*N) by Montgomery square-and-multiply, as (2R)^k stands for 2^k.
__crypto_x509_ff_r2() {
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
    if ! __crypto_x509_ff_less _r2_x _r2_mm; then
      _r2_c=0
      for ((_r2_i = 0; _r2_i < _r2_n; _r2_i++)); do
        ((_r2_v = _r2_x[_r2_i] - _r2_mm[_r2_i] - _r2_c, _r2_c = _r2_v < 0, _r2_x[_r2_i] = _r2_v & _r2_mask, 1))
      done
    fi
  done
  __crypto_x509_ff_load "$6" _r2_x "$_r2_n"; __crypto_x509_ff_load "$7" _r2_x "$_r2_n"
  for ((_r2_k = 0; _r2_e >> _r2_k > 1; _r2_k++)); do :; done      # _r2_k = index of the top bit of B*N
  for ((_r2_k--; _r2_k >= 0; _r2_k--)); do
    ((_r2_sq, 1))
    ((_r2_e >> _r2_k & 1)) && ((_r2_mul, 1))
  done
  return 0
}

# ---------------------------------------------------------------------------
# ECDSA on P-256 and P-384 with the fast arithmetic
# ---------------------------------------------------------------------------
#
# Limbs of 29 bits: 10 for P-256 (R = 2^290), 14 for P-384 (R = 2^406), which leaves R at least
# 2^22 times the prime, far more than the lazy values below need.  All of it is generated once per
# curve (__crypto_x509_ec_init) and kept in __CRYPTO_X509_EC, keyed "WIDTH:name":
#   dbl                        the point doubling, one expression
#   addg addgn addq addqn      adding G, -G, Q, -Q to the running point, one expression each
#   ldg ldgn ldq ldqn          the same when the running point is still "nothing": a copy
#   qin, zz, chk, s0, ssq, smul, su   the smaller steps (see __crypto_x509_ecdsa_fast)
#   loadp, loadn               the constants, as assignments
# The running point (X:Y:Z) is Jacobian, in Montgomery form, in the scalars _ex, _ey, _ez.
#
# Unlike the array code there is no test for the exceptional cases of the addition (adding a
# point to itself or to its negative).  They make Z zero, and Z then stays zero to the end, so
# __crypto_x509_ecdsa_fast reports "undecided" for a zero Z and the caller runs the array code, which
# handles them.  They do not happen for honest signatures.

declare -Ag __CRYPTO_X509_EC=()
__CRYPTO_X509_EC_VARS=()

__crypto_x509_ec_init() { # WIDTH (32 or 48)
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
  if ((${#__CRYPTO_X509_EC_VARS[@]} == 0)); then
    for _ei_k in _ex _ey _ez _e1 _e2 _e3 _e4 _e5 _e6 _e7 _ea _eb _ed _eg _egx _egy _egn _eqx _eqy _eqn \
                 _err _erm _eone _ebm _sa _sb _sw _su _sv _sz _sr _s1 _t _q; do
      for ((_ei_i = 0; _ei_i < 14; _ei_i++)); do __CRYPTO_X509_EC_VARS+=("$_ei_k$_ei_i"); done
    done
    __CRYPTO_X509_EC_VARS+=(_u _c _zt)
  fi
  local "${__CRYPTO_X509_EC_VARS[@]}"
  local -a _ei_bytes=() _ei_P=() _ei_N=() _ei_rm=() _ei_t=()
  local _ei_pmul _ei_psqr _ei_nmul _ei_nsqr _ei_sq= _ei_mul=
  data.bytes.fromhex "$_ei_p" _ei_bytes; __crypto_x509_ff_from_bytes _ei_bytes 29 "$_ei_n" _ei_P || return 1
  data.bytes.fromhex "$_ei_o" _ei_bytes; __crypto_x509_ff_from_bytes _ei_bytes 29 "$_ei_n" _ei_N || return 1
  # For the multiplication the prime is given as signed digits instead of limbs (the same number:
  # the sum of digit*2^(29 i)).  Both primes are a few powers of two, so that is four small
  # digits, and four terms per reduction step where the limbs would give six (P-256) or thirteen.
  #   P-256: 2^256 - 2^224 + 2^192 + 2^96 - 1       P-384: 2^384 - 2^128 - 2^96 + 2^32 - 1
  local -a _ei_D=(-1 0 0 512 0 0 262144 -2097152 16777216 0)
  ((_ei_n == 14)) && _ei_D=(-1 8 0 -512 -4096 0 0 0 0 0 0 0 0 128)
  __crypto_x509_ff_gen _ei_D "$_ei_n" 29 _ei_pmul _ei_psqr
  __crypto_x509_ff_gen _ei_N "$_ei_n" 29 _ei_nmul _ei_nsqr

  # -- constants of the field mod p: R^2, R (= 1 in Montgomery form), 1, G, -G, b
  __crypto_x509_ff_op _ei_sq "$_ei_psqr" _e1 _e1; __crypto_x509_ff_op _ei_mul "$_ei_pmul" _e1 _e1 _e2
  __crypto_x509_ff_r2 _ei_P "$_ei_n" 29 _ei_sq _ei_mul _e1 _e2 _ei_rm || return 1
  _ei_e=
  data.bytes.fromhex "$_ei_gx" _ei_bytes; __crypto_x509_ff_from_bytes _ei_bytes 29 "$_ei_n" _ei_t; __crypto_x509_ff_load _e3 _ei_t "$_ei_n"
  __crypto_x509_ff_op _ei_e "$_ei_pmul" _egx _e3 _e1
  _ei_e+=1; ((_ei_e))
  _ei_e=
  data.bytes.fromhex "$_ei_gy" _ei_bytes; __crypto_x509_ff_from_bytes _ei_bytes 29 "$_ei_n" _ei_t; __crypto_x509_ff_load _e3 _ei_t "$_ei_n"
  __crypto_x509_ff_op _ei_e "$_ei_pmul" _egy _e3 _e1
  __crypto_x509_ff_lin _ei_e _ei_P "$_ei_n" 29 _egn "-_egy#" 2
  _ei_e+=1; ((_ei_e))
  _ei_e=
  data.bytes.fromhex "$_ei_b" _ei_bytes; __crypto_x509_ff_from_bytes _ei_bytes 29 "$_ei_n" _ei_t; __crypto_x509_ff_load _e3 _ei_t "$_ei_n"
  __crypto_x509_ff_op _ei_e "$_ei_pmul" _ebm _e3 _e1
  _ei_e+=1; ((_ei_e))
  _ei_s=
  for ((_ei_i = 0; _ei_i < _ei_n; _ei_i++)); do
    for _ei_k in _egx _egy _egn _ebm; do _ei_v=$_ei_k$_ei_i; _ei_s+="$_ei_v=${!_ei_v},"; done
    _ei_v=_e1$_ei_i
    _ei_s+="_err$_ei_i=${!_ei_v},_erm$_ei_i=${_ei_rm[_ei_i]},_eone$_ei_i=$((_ei_i == 0)),"
  done
  __CRYPTO_X509_EC[$_ei_w:loadp]=${_ei_s}1

  # -- constants mod the group order n: R^2
  _ei_sq= _ei_mul=
  __crypto_x509_ff_op _ei_sq "$_ei_nsqr" _sa _sa; __crypto_x509_ff_op _ei_mul "$_ei_nmul" _sa _sa _sb
  __crypto_x509_ff_r2 _ei_N "$_ei_n" 29 _ei_sq _ei_mul _sa _sb _ei_rm || return 1
  _ei_s=
  for ((_ei_i = 0; _ei_i < _ei_n; _ei_i++)); do _ei_v=_sa$_ei_i; _ei_s+="_sw$_ei_i=${!_ei_v},"; done
  __CRYPTO_X509_EC[$_ei_w:loadn]=${_ei_s}1
  __CRYPTO_X509_EC[$_ei_w:ssq]=${_ei_sq}1
  __CRYPTO_X509_EC[$_ei_w:smul]=${_ei_mul}1
  # s0: _sb = s in Montgomery form (s itself in _s1), _sa = _sb.   su: u1 = z/s, u2 = r/s
  # (z in _sz, r in _sr, 1/s in Montgomery form in _sa; plain * Montgomery = plain)
  _ei_e=
  __crypto_x509_ff_op _ei_e "$_ei_nmul" _sb _s1 _sw
  for ((_ei_i = 0; _ei_i < _ei_n; _ei_i++)); do _ei_e+="_sa$_ei_i=_sb$_ei_i,"; done
  __CRYPTO_X509_EC[$_ei_w:s0]=${_ei_e}1
  _ei_e=
  __crypto_x509_ff_op _ei_e "$_ei_nmul" _su _sz _sa; __crypto_x509_ff_op _ei_e "$_ei_nmul" _sv _sr _sa
  __CRYPTO_X509_EC[$_ei_w:su]=${_ei_e}1
  # the bits of n-2 after the leading one (the exponent of the inversion mod n)
  data.bytes.fromhex "$_ei_o2" _ei_bytes
  _ei_s=
  for _ei_v in "${_ei_bytes[@]}"; do
    for ((_ei_i = 7; _ei_i >= 0; _ei_i--)); do _ei_s+=$((_ei_v >> _ei_i & 1)); done
  done
  _ei_s=${_ei_s#"${_ei_s%%1*}"}; __CRYPTO_X509_EC[$_ei_w:nbits]=${_ei_s#1}

  # -- point doubling (a = -3; dbl-2001-b).  In brackets: the value is below that many p.
  # In: X, Y [18], Z [6].  Out: X, Y [18], Z [6].  A product is [2].
  _ei_e=
  __crypto_x509_ff_op  _ei_e "$_ei_psqr" _ed _ez                                # delta = Z^2
  __crypto_x509_ff_op  _ei_e "$_ei_psqr" _eg _ey                                # gamma = Y^2
  __crypto_x509_ff_op  _ei_e "$_ei_pmul" _eb _ex _eg                            # beta = X*gamma
  __crypto_x509_ff_lin _ei_e _ei_P "$_ei_n" 29 _e1 "3*(_ex#-_ed#)" 6            # 3(X - delta)     [60]
  __crypto_x509_ff_lin _ei_e _ei_P "$_ei_n" 29 _e2 "_ex#+_ed#" 0                # X + delta        [20]
  __crypto_x509_ff_op  _ei_e "$_ei_pmul" _ea _e1 _e2                            # alpha
  __crypto_x509_ff_op  _ei_e "$_ei_psqr" _e1 _ea                                # alpha^2
  __crypto_x509_ff_lin _ei_e _ei_P "$_ei_n" 29 _e2 "_ey#+_ez#" 0                # Y + Z            [24]
  __crypto_x509_ff_op  _ei_e "$_ei_psqr" _e3 _e2
  __crypto_x509_ff_lin _ei_e _ei_P "$_ei_n" 29 _ez "_e3#-_eg#-_ed#" 4           # Z3 = (Y+Z)^2 - gamma - delta   [6]
  __crypto_x509_ff_lin _ei_e _ei_P "$_ei_n" 29 _ex "_e1#-8*_eb#" 16             # X3 = alpha^2 - 8 beta          [18]
  __crypto_x509_ff_lin _ei_e _ei_P "$_ei_n" 29 _e2 "4*_eb#-_ex#" 18             # 4 beta - X3      [26]
  __crypto_x509_ff_op  _ei_e "$_ei_pmul" _e3 _ea _e2
  __crypto_x509_ff_op  _ei_e "$_ei_psqr" _e1 _eg                                # gamma^2
  __crypto_x509_ff_lin _ei_e _ei_P "$_ei_n" 29 _ey "_e3#-8*_e1#" 16             # Y3 = alpha(4 beta - X3) - 8 gamma^2   [18]
  __CRYPTO_X509_EC[$_ei_w:dbl]=${_ei_e}1

  # -- adding an affine point (x, y), both [2] (madd-2007-bl), and the plain copy
  local _ei_ax _ei_ay
  for _ei_k in g gn q qn; do
    case $_ei_k in g) _ei_ax=_egx _ei_ay=_egy ;; gn) _ei_ax=_egx _ei_ay=_egn ;; q) _ei_ax=_eqx _ei_ay=_eqy ;; qn) _ei_ax=_eqx _ei_ay=_eqn ;; esac
    _ei_e=
    __crypto_x509_ff_op  _ei_e "$_ei_psqr" _e1 _ez                              # Z^2
    __crypto_x509_ff_op  _ei_e "$_ei_pmul" _e2 "$_ei_ax" _e1                    # U2 = x Z^2
    __crypto_x509_ff_op  _ei_e "$_ei_pmul" _e3 _e1 _ez                          # Z^3
    __crypto_x509_ff_op  _ei_e "$_ei_pmul" _e4 "$_ei_ay" _e3                    # S2 = y Z^3
    __crypto_x509_ff_lin _ei_e _ei_P "$_ei_n" 29 _e5 "_e2#-_ex#" 18             # H = U2 - X       [20]
    __crypto_x509_ff_op  _ei_e "$_ei_psqr" _e6 _e5                              # H^2
    __crypto_x509_ff_lin _ei_e _ei_P "$_ei_n" 29 _e3 "_ez#+_e5#" 0              # Z + H            [26]
    __crypto_x509_ff_op  _ei_e "$_ei_psqr" _e7 _e3
    __crypto_x509_ff_lin _ei_e _ei_P "$_ei_n" 29 _ez "_e7#-_e1#-_e6#" 4         # Z3 = (Z+H)^2 - Z^2 - H^2   [6]
    __crypto_x509_ff_lin _ei_e _ei_P "$_ei_n" 29 _e3 "4*_e6#" 0                 # I = 4 H^2        [8]
    __crypto_x509_ff_op  _ei_e "$_ei_pmul" _e7 _e5 _e3                          # J = H I
    __crypto_x509_ff_op  _ei_e "$_ei_pmul" _e2 _ex _e3                          # V = X I
    __crypto_x509_ff_lin _ei_e _ei_P "$_ei_n" 29 _e4 "2*(_e4#-_ey#)" 36         # r = 2(S2 - Y)    [40]
    __crypto_x509_ff_op  _ei_e "$_ei_psqr" _e1 _e4
    __crypto_x509_ff_lin _ei_e _ei_P "$_ei_n" 29 _ex "_e1#-_e7#-2*_e2#" 6       # X3 = r^2 - J - 2V   [8]
    __crypto_x509_ff_lin _ei_e _ei_P "$_ei_n" 29 _e3 "_e2#-_ex#" 8              # V - X3           [10]
    __crypto_x509_ff_op  _ei_e "$_ei_pmul" _e1 _e4 _e3
    __crypto_x509_ff_op  _ei_e "$_ei_pmul" _e3 _ey _e7                          # Y J
    __crypto_x509_ff_lin _ei_e _ei_P "$_ei_n" 29 _ey "_e1#-2*_e3#" 4            # Y3 = r(V - X3) - 2 Y J   [6]
    __CRYPTO_X509_EC[$_ei_w:add$_ei_k]=${_ei_e}1
    _ei_e=
    for ((_ei_i = 0; _ei_i < _ei_n; _ei_i++)); do _ei_e+="_ex$_ei_i=$_ei_ax$_ei_i,_ey$_ei_i=$_ei_ay$_ei_i,_ez$_ei_i=_erm$_ei_i,"; done
    __CRYPTO_X509_EC[$_ei_w:ld$_ei_k]=${_ei_e}1
  done

  # qin: Q into Montgomery form (x in _e1, y in _e2), -Q, and _zt = (y^2 = x^3 - 3x + b)
  _ei_e=
  __crypto_x509_ff_op  _ei_e "$_ei_pmul" _eqx _e1 _err
  __crypto_x509_ff_op  _ei_e "$_ei_pmul" _eqy _e2 _err
  __crypto_x509_ff_lin _ei_e _ei_P "$_ei_n" 29 _eqn "-_eqy#" 2
  __crypto_x509_ff_op  _ei_e "$_ei_psqr" _e1 _eqy
  __crypto_x509_ff_op  _ei_e "$_ei_psqr" _e2 _eqx
  __crypto_x509_ff_op  _ei_e "$_ei_pmul" _e3 _e2 _eqx
  __crypto_x509_ff_lin _ei_e _ei_P "$_ei_n" 29 _e4 "_e1#-_e3#+3*_eqx#-_ebm#" 4
  __crypto_x509_ff_zt  _ei_e "$_ei_pmul" _ei_P "$_ei_n" _e4 _eone _e6
  __CRYPTO_X509_EC[$_ei_w:qin]=${_ei_e}1
  # zz: _zt = (Z = 0)
  _ei_e=
  __crypto_x509_ff_zt  _ei_e "$_ei_pmul" _ei_P "$_ei_n" _ez _eone _e6
  __CRYPTO_X509_EC[$_ei_w:zz]=${_ei_e}1
  # chk: _zt = (X = c Z^2), the affine x coordinate being X/Z^2 (c, plain, in _e2)
  _ei_e=
  __crypto_x509_ff_op  _ei_e "$_ei_psqr" _e1 _ez
  __crypto_x509_ff_op  _ei_e "$_ei_pmul" _e3 _e2 _err
  __crypto_x509_ff_op  _ei_e "$_ei_pmul" _e4 _e3 _e1
  __crypto_x509_ff_lin _ei_e _ei_P "$_ei_n" 29 _e5 "_ex#-_e4#" 2
  __crypto_x509_ff_zt  _ei_e "$_ei_pmul" _ei_P "$_ei_n" _e5 _eone _e6
  __CRYPTO_X509_EC[$_ei_w:chk]=${_ei_e}1
  __CRYPTO_X509_EC[$_ei_w:p]=${_ei_P[*]}
  __CRYPTO_X509_EC[$_ei_w:n]=${_ei_N[*]}
  __CRYPTO_X509_EC[$_ei_w:limbs]=$_ei_n
}

# __crypto_x509_ff_naf LIMBS B OUT   the non-adjacent form of a number (limbs below 2^B but for the top
# one): digits -1, 0, 1, lowest first.  Digit i is bit i+1 of 3x minus bit i+1 of x.
__crypto_x509_ff_naf() {
  local -n _nf_in=$1 _nf_out=$3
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
}

# __crypto_x509_ecdsa_fast QX_BYTES QY_BYTES SIGNATURE_BYTES MESSAGE_HASH
# Status 0: the signature is valid.  1: it is not.  2: undecided (an exceptional case of the
# point arithmetic): the caller must decide with the array code.
__crypto_x509_ecdsa_fast() {
  local -n _ef_qx=$1 _ef_qy=$2 _ef_sig=$3 _ef_hash=$4
  local _ef_w=${#_ef_qx[@]} _ef_e _ef_bits _ef_dbl _ef_d
  local -i _ef_n _ef_i _ef_tag _ef_off _ef_len _ef_next _ef_on=0 _ef_c
  local IFS=$' \t\n'
  ((_ef_w == 32 || _ef_w == 48)) && ((${#_ef_qy[@]} == _ef_w)) || return 1
  [[ -n ${__CRYPTO_X509_EC[$_ef_w:limbs]:-} ]] || __crypto_x509_ec_init "$_ef_w" || return 2
  _ef_n=${__CRYPTO_X509_EC[$_ef_w:limbs]}
  local "${__CRYPTO_X509_EC_VARS[@]}"
  local -a _ef_seq=() _ef_rb=() _ef_sb=() _ef_zb=() _ef_r=() _ef_s=() _ef_z=() _ef_x=() _ef_y=()
  local -a _ef_P=(${__CRYPTO_X509_EC[$_ef_w:p]}) _ef_N=(${__CRYPTO_X509_EC[$_ef_w:n]}) _ef_u1=() _ef_u2=() _ef_n1=() _ef_n2=() _ef_zero=()

  # the signature: SEQUENCE { INTEGER r, INTEGER s }, 0 < r, s < n
  __crypto_x509_der_read _ef_sig 0 _ef_tag _ef_off _ef_len _ef_next || return 1
  ((_ef_tag == 48 && _ef_next == ${#_ef_sig[@]})) || return 1
  _ef_seq=("${_ef_sig[@]:_ef_off:_ef_len}")
  __crypto_x509_der_read _ef_seq 0 _ef_tag _ef_off _ef_len _ef_next || return 1; ((_ef_tag == 2)) || return 1
  _ef_rb=("${_ef_seq[@]:_ef_off:_ef_len}")
  __crypto_x509_der_read _ef_seq "$_ef_next" _ef_tag _ef_off _ef_len _ef_next || return 1; ((_ef_tag == 2)) || return 1
  _ef_sb=("${_ef_seq[@]:_ef_off:_ef_len}")
  _ef_zb=("${_ef_hash[@]:0:_ef_w}")
  __crypto_x509_ff_from_bytes _ef_rb 29 "$_ef_n" _ef_r || return 1
  __crypto_x509_ff_from_bytes _ef_sb 29 "$_ef_n" _ef_s || return 1
  __crypto_x509_ff_from_bytes _ef_zb 29 "$_ef_n" _ef_z || return 1
  __crypto_x509_ff_from_bytes _ef_qx 29 "$_ef_n" _ef_x || return 1
  __crypto_x509_ff_from_bytes _ef_qy 29 "$_ef_n" _ef_y || return 1
  for ((_ef_i = 0; _ef_i < _ef_n; _ef_i++)); do _ef_zero[_ef_i]=0; done
  __crypto_x509_ff_less _ef_zero _ef_r && __crypto_x509_ff_less _ef_r _ef_N || return 1
  __crypto_x509_ff_less _ef_zero _ef_s && __crypto_x509_ff_less _ef_s _ef_N || return 1
  __crypto_x509_ff_less _ef_x _ef_P && __crypto_x509_ff_less _ef_y _ef_P || return 1

  # mod n: 1/s = s^(n-2), then u1 = z/s and u2 = r/s
  __crypto_x509_ff_load _s1 _ef_s "$_ef_n"; __crypto_x509_ff_load _sz _ef_z "$_ef_n"; __crypto_x509_ff_load _sr _ef_r "$_ef_n"
  local _ef_sq=${__CRYPTO_X509_EC[$_ef_w:ssq]} _ef_mul=${__CRYPTO_X509_EC[$_ef_w:smul]}
  _ef_e=${__CRYPTO_X509_EC[$_ef_w:loadn]}; ((_ef_e))
  _ef_e=${__CRYPTO_X509_EC[$_ef_w:s0]}; ((_ef_e))
  _ef_bits=${__CRYPTO_X509_EC[$_ef_w:nbits]}
  for ((_ef_i = 0; _ef_i < ${#_ef_bits}; _ef_i++)); do
    ((_ef_sq))
    [[ ${_ef_bits:_ef_i:1} == 0 ]] || ((_ef_mul))
  done
  _ef_e=${__CRYPTO_X509_EC[$_ef_w:su]}; ((_ef_e))
  __crypto_x509_ff_store _su "$_ef_n" _ef_u1; __crypto_x509_ff_store _sv "$_ef_n" _ef_u2
  __crypto_x509_ff_naf _ef_u1 29 _ef_n1; __crypto_x509_ff_naf _ef_u2 29 _ef_n2

  # mod p: the constants, Q (which must be on the curve), then u1*G + u2*Q
  _ef_e=${__CRYPTO_X509_EC[$_ef_w:loadp]}; ((_ef_e))
  __crypto_x509_ff_load _e1 _ef_x "$_ef_n"; __crypto_x509_ff_load _e2 _ef_y "$_ef_n"
  _ef_e=${__CRYPTO_X509_EC[$_ef_w:qin]}; ((_ef_e))
  ((_zt)) || return 1
  _ef_dbl=${__CRYPTO_X509_EC[$_ef_w:dbl]}
  local _ef_ag=${__CRYPTO_X509_EC[$_ef_w:addg]} _ef_agn=${__CRYPTO_X509_EC[$_ef_w:addgn]} _ef_aq=${__CRYPTO_X509_EC[$_ef_w:addq]} _ef_aqn=${__CRYPTO_X509_EC[$_ef_w:addqn]}
  local _ef_lg=${__CRYPTO_X509_EC[$_ef_w:ldg]} _ef_lgn=${__CRYPTO_X509_EC[$_ef_w:ldgn]} _ef_lq=${__CRYPTO_X509_EC[$_ef_w:ldq]} _ef_lqn=${__CRYPTO_X509_EC[$_ef_w:ldqn]}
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
  _ef_e=${__CRYPTO_X509_EC[$_ef_w:zz]}; ((_ef_e))
  ((_zt)) && return 2

  # valid when the x coordinate of the point is r mod n: x = r, or x = r + n when that is below p
  _ef_e=${__CRYPTO_X509_EC[$_ef_w:chk]}
  __crypto_x509_ff_load _e2 _ef_r "$_ef_n"; ((_ef_e))
  ((_zt)) && return 0
  _ef_c=0
  for ((_ef_i = 0; _ef_i < _ef_n; _ef_i++)); do
    ((_ef_c += _ef_r[_ef_i] + _ef_N[_ef_i], _ef_r[_ef_i] = _ef_c & 536870911, _ef_c >>= 29, 1))
  done
  ((_ef_c == 0)) && __crypto_x509_ff_less _ef_r _ef_P || return 1
  __crypto_x509_ff_load _e2 _ef_r "$_ef_n"; ((_ef_e))
  ((_zt)) && return 0
  return 1
}


# ---------------------------------------------------------------------------
# RSA public operation with the fast arithmetic: limbs of 26 bits (the array format of this file)
# ---------------------------------------------------------------------------

__crypto_x509_bn_pow_public() { # BASE EXP_BYTES MOD OUT_BYTES   (BASE, MOD: 26-bit limbs; MOD odd)
  local -n _bp_base=$1 _bp_exp=$2 _bp_mod=$3 _bp_out=$4
  local -i _bp_count=${#_bp_mod[@]} _bp_n _bp_i _bp_bit _bp_l=0 _bp_v _bp_on=0
  local _bp_cmp _bp_sq _bp_ml
  local -a _bp_rm=() _bp_res=() _bp_one=(1) _bp_vars=() _bp_m=()
  ((_bp_count > 0 && (_bp_mod[0] & 1) == 1)) || return 1
  __crypto_x509_bn_compare _bp_base _bp_mod _bp_cmp; ((_bp_cmp < 0)) || return 1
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
  __crypto_x509_ff_gen _bp_m "$_bp_n" 26 _bp_ml _bp_sq _ra _rb _ra
  _bp_ml+=, _bp_sq+=,
  # _ra = R^2; then BASE into Montgomery form (BASE * R^2), kept in _rb
  __crypto_x509_ff_r2 _bp_m "$_bp_n" 26 _bp_sq _bp_ml _ra _rb _bp_rm || return 1
  _bp_sq+=1 _bp_ml+=1
  __crypto_x509_ff_load _rb _bp_base "$_bp_n"; ((_bp_ml))
  __crypto_x509_ff_store _ra "$_bp_n" _bp_res; __crypto_x509_ff_load _rb _bp_res "$_bp_n"
  # square and multiply from the top bit of the exponent; the result is 1 (that is R) for exponent 0
  __crypto_x509_ff_load _ra _bp_rm "$_bp_n"
  for ((_bp_i = 0; _bp_i < ${#_bp_exp[@]}; _bp_i++)); do
    for ((_bp_bit = 7; _bp_bit >= 0; _bp_bit--)); do
      ((_bp_on)) && ((_bp_sq))
      if ((_bp_exp[_bp_i] >> _bp_bit & 1)); then ((_bp_ml)); _bp_on=1; fi
    done
  done
  # out of Montgomery form: a result in [0, m], where m itself stands for 0
  __crypto_x509_ff_load _rb _bp_one "$_bp_n"; ((_bp_ml))
  __crypto_x509_ff_store _ra "$_bp_n" _bp_res
  if [[ "${_bp_res[*]}" == "${_bp_m[*]}" ]]; then
    for ((_bp_i = 0; _bp_i < _bp_n; _bp_i++)); do _bp_res[_bp_i]=0; done
  fi
  __crypto_x509_ff_to_bytes _bp_res 26 "$(( (_bp_count * 26 + 7) / 8 ))" _bp_out
}

# PEM certificate bundles, using only Bash.
# __crypto_x509_pem_read FILE OUT_B64_ARRAY   one element per certificate: its base64 text, checked for
# alphabet and length but not decoded (a CA bundle has over a hundred certificates and a chain
# needs one of them: see __crypto_x509_verify_peer_chain).
__crypto_x509_pem_read() { # FILE OUT_B64_ARRAY
  local file=$1 line in_pem=0 encoded=
  local -n _pr_out=$2
  _pr_out=()
  [[ -r $file ]] || { X509_ERROR="cannot read CA bundle: $file"; return 1; }
  while IFS= read -r line || [[ -n $line ]]; do
    case $line in
      '-----BEGIN CERTIFICATE-----') ((in_pem==0)) || return 1; in_pem=1; encoded= ;;
      '-----END CERTIFICATE-----')
        ((in_pem==1 && ${#encoded}%4==0 && ${#encoded}>0)) || return 1
        [[ ${encoded%=} != *=?* ]] || return 1              # padding only at the very end
        _pr_out+=("$encoded"); in_pem=0 ;;
      *) if ((in_pem)); then line=${line//[[:space:]]/}; [[ $line != *[^A-Za-z0-9+\/=]* ]] || return 1; encoded+=$line; fi ;;
    esac
  done <"$file"
  ((in_pem==0 && ${#_pr_out[@]}>0)) || { X509_ERROR='CA bundle contains no PEM certificates'; return 1; }
}

# __crypto_x509_b64_hex BASE64 OUTVAR   decode to hex: eight characters (six bytes) per step, and the
# last four, which may be padded, on their own
__crypto_x509_b64_hex() {
  local _bx_e=$1 _bx_c _bx_h _bx_hex= _bx_ch
  local -i _bx_i _bx_n=$(( ${#1} - 4 )) _bx_a _bx_b _bx_c2 _bx_d
  ((_bx_n >= 0 && _bx_n % 4 == 0)) || return 1
  for ((_bx_i = 0; _bx_i + 8 <= _bx_n; _bx_i += 8)); do
    _bx_c=${_bx_e:_bx_i:8}
    printf -v _bx_h '%012x' "$(( ${__CRYPTO_X509_BASE64_INDEX[${_bx_c:0:1}]}<<42 | ${__CRYPTO_X509_BASE64_INDEX[${_bx_c:1:1}]}<<36 | ${__CRYPTO_X509_BASE64_INDEX[${_bx_c:2:1}]}<<30 | ${__CRYPTO_X509_BASE64_INDEX[${_bx_c:3:1}]}<<24 | ${__CRYPTO_X509_BASE64_INDEX[${_bx_c:4:1}]}<<18 | ${__CRYPTO_X509_BASE64_INDEX[${_bx_c:5:1}]}<<12 | ${__CRYPTO_X509_BASE64_INDEX[${_bx_c:6:1}]}<<6 | ${__CRYPTO_X509_BASE64_INDEX[${_bx_c:7:1}]} ))"
    _bx_hex+=$_bx_h
  done
  for ((; _bx_i < ${#_bx_e}; _bx_i += 4)); do
    _bx_c=${_bx_e:_bx_i:4}
    _bx_a=${__CRYPTO_X509_BASE64_INDEX[${_bx_c:0:1}]:-0}; _bx_b=${__CRYPTO_X509_BASE64_INDEX[${_bx_c:1:1}]:-0}
    _bx_ch=${_bx_c:2:1}; _bx_c2=0; [[ $_bx_ch == = ]] || _bx_c2=${__CRYPTO_X509_BASE64_INDEX[$_bx_ch]:-0}
    _bx_ch=${_bx_c:3:1}; _bx_d=0; [[ $_bx_ch == = ]] || _bx_d=${__CRYPTO_X509_BASE64_INDEX[$_bx_ch]:-0}
    printf -v _bx_h '%02x' "$(( _bx_a << 2 | _bx_b >> 4 ))"; _bx_hex+=$_bx_h
    [[ ${_bx_c:2:1} == = ]] || { printf -v _bx_h '%02x' "$(( (_bx_b & 15) << 4 | _bx_c2 >> 2 ))"; _bx_hex+=$_bx_h; }
    [[ ${_bx_c:3:1} == = ]] || { printf -v _bx_h '%02x' "$(( (_bx_c2 & 3) << 6 | _bx_d ))"; _bx_hex+=$_bx_h; }
  done
  printf -v "$2" %s "$_bx_hex"
}

# __crypto_x509_pem_bundle FILE OUT_HEX_ARRAY   every certificate of FILE, decoded: DER as hex
__crypto_x509_pem_bundle() { # FILE OUT_HEX_ARRAY
  local -n _pem_out=$2
  local -a _pem_b64=()
  local _pem_e _pem_hex
  _pem_out=()
  __crypto_x509_pem_read "$1" _pem_b64 || return 1
  for _pem_e in "${_pem_b64[@]}"; do
    __crypto_x509_b64_hex "$_pem_e" _pem_hex || return 1
    _pem_out+=("$_pem_hex")
  done
}

# __crypto_x509_b64_needles BYTES OUT_ARRAY   three base64 strings, one of which occurs in the base64
# text of any data that contains BYTES: BYTES can start at a position that is 0, 1 or 2 past a
# multiple of three, and for each case the whole 3-byte groups inside it encode to fixed text.
__crypto_x509_b64_needles() {
  local -n _bn_in=$1 _bn_out=$2
  local _bn_al='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/' _bn_s
  local -i _bn_k _bn_i _bn_v _bn_len=${#_bn_in[@]}
  _bn_out=()
  for _bn_k in 0 1 2; do
    _bn_s=
    for ((_bn_i = _bn_k; _bn_i + 3 <= _bn_len; _bn_i += 3)); do
      _bn_v=$(( _bn_in[_bn_i] << 16 | _bn_in[_bn_i+1] << 8 | _bn_in[_bn_i+2] ))
      _bn_s+=${_bn_al:_bn_v>>18:1}${_bn_al:_bn_v>>12&63:1}${_bn_al:_bn_v>>6&63:1}${_bn_al:_bn_v&63:1}
    done
    _bn_out+=("$_bn_s")
  done
}

__crypto_x509_dns_match() { # HOST PATTERN
  local host=${1,,} pattern=${2,,}
  if [[ $pattern == \*.* ]]; then
    local suffix=${pattern#*.} first=${host%%.*}
    [[ $host == *.* && -n $first && $first != *.* && ${host#*.} == "$suffix" ]]
  else
    [[ $host == "$pattern" ]]
  fi
}

__crypto_x509_ip_to_hex() { # IP_LITERAL OUT_HEX
  local _ip_address=${1,,} _ip_hex= _ip_part _ip_idx _ip_value _ip_padded _ip_left_s _ip_right_s _ip_v4 _ip_g1 _ip_g2
  local -n _ip_out=$2
  local -a _ip_left=() _ip_right=() _ip_groups=() _ip_bytes=()
  _ip_out=
  if [[ $_ip_address == *:* ]]; then
    [[ $_ip_address != *%* ]] || return 1
    if [[ $_ip_address == *.* ]]; then
      _ip_v4=${_ip_address##*:}
      IFS=. read -r -a _ip_groups <<<"$_ip_v4"
      ((${#_ip_groups[@]}==4)) || return 1
      _ip_bytes=()
      for _ip_part in "${_ip_groups[@]}"; do
        [[ $_ip_part =~ ^[0-9]{1,3}$ ]] || return 1
        _ip_value=$((10#$_ip_part)); ((_ip_value<=255)) || return 1
        _ip_bytes+=("$_ip_value")
      done
      _ip_g1=$(((_ip_bytes[0]<<8)|_ip_bytes[1])); _ip_g2=$(((_ip_bytes[2]<<8)|_ip_bytes[3]))
      printf -v _ip_part '%x' "$_ip_g1"; _ip_g1=$_ip_part
      printf -v _ip_part '%x' "$_ip_g2"; _ip_g2=$_ip_part
      _ip_address="${_ip_address%:*}:$_ip_g1:$_ip_g2"
    fi
    if [[ $_ip_address == *::* ]]; then
      _ip_left_s=${_ip_address%%::*}; _ip_right_s=${_ip_address#*::}
      [[ $_ip_right_s != *::* ]] || return 1
      if [[ -n $_ip_left_s ]]; then IFS=: read -r -a _ip_left <<<"$_ip_left_s"; fi
      if [[ -n $_ip_right_s ]]; then IFS=: read -r -a _ip_right <<<"$_ip_right_s"; fi
      ((${#_ip_left[@]}+${#_ip_right[@]}<8)) || return 1
      _ip_groups=("${_ip_left[@]}")
      for ((_ip_idx=${#_ip_left[@]}+${#_ip_right[@]};_ip_idx<8;_ip_idx++)); do _ip_groups+=(0); done
      _ip_groups+=("${_ip_right[@]}")
    else
      IFS=: read -r -a _ip_groups <<<"$_ip_address"
      ((${#_ip_groups[@]}==8)) || return 1
    fi
    ((${#_ip_groups[@]}==8)) || return 1
    for _ip_part in "${_ip_groups[@]}"; do
      [[ $_ip_part =~ ^[0-9a-f]{1,4}$ ]] || return 1
      _ip_value=$((16#$_ip_part)); printf -v _ip_padded '%04x' "$_ip_value"; _ip_hex+=$_ip_padded
    done
    _ip_out=$_ip_hex
    return 0
  fi
  [[ $_ip_address =~ ^[0-9]+([.][0-9]+){3}$ ]] || return 1
  IFS=. read -r -a _ip_groups <<<"$_ip_address"
  ((${#_ip_groups[@]}==4)) || return 1
  for _ip_part in "${_ip_groups[@]}"; do
    [[ $_ip_part =~ ^[0-9]{1,3}$ ]] || return 1
    _ip_value=$((10#$_ip_part)); ((_ip_value<=255)) || return 1
    _ip_bytes+=("$_ip_value")
  done
  data.bytes.tohex _ip_bytes _ip_out
}

__crypto_x509_cert_check_time_name() { # HOST
  local host=${1,,} now=${EPOCHSECONDS:-0} name matched=0 numeric=0 iphex
  (( now >= __CRYPTO_X509_NOT_BEFORE && now <= __CRYPTO_X509_NOT_AFTER )) || { X509_ERROR='certificate is outside its validity period'; return 1; }
  if [[ $host == *:* || $host =~ ^[0-9]+([.][0-9]+){3}$ ]]; then
    numeric=1
    __crypto_x509_ip_to_hex "$host" iphex || { X509_ERROR='invalid IP address in URL'; return 1; }
  fi
  if ((numeric)); then
    for name in "${__CRYPTO_X509_IP_NAMES[@]}"; do [[ ${name,,} == "$iphex" ]] && matched=1; done
  else
    for name in "${__CRYPTO_X509_DNS_NAMES[@]}"; do __crypto_x509_dns_match "$host" "$name" && matched=1; done
    if (( ! __CRYPTO_X509_SAN_PRESENT )); then X509_ERROR='certificate has no subjectAltName'; return 1; fi
  fi
  ((matched)) || { X509_ERROR='certificate hostname does not match'; return 1; }
}

__crypto_x509_cert_signature_check() { # CHILD_DER_ARRAY ISSUER_KEY_TYPE ISSUER_KEY_1 ISSUER_KEY_2
  local -n _csc_der=$1 _csc_k1=$3 _csc_k2=$4
  local issuer_type=$2 started=$SECONDS
  local -a digest=()
  __crypto_x509_cert_parse _csc_der || return 1
  if [[ $__CRYPTO_X509_CERT_SIG_OID == 1.2.840.10045.4.3.3 ]]; then
    crypto.hash.sha384 __CRYPTO_X509_CERT_TBS digest
  else
    crypto.hash.sha256 __CRYPTO_X509_CERT_TBS digest
  fi
  local verify_rc=0
  if [[ $__CRYPTO_X509_CERT_SIG_OID == 1.2.840.113549.1.1.11 && $issuer_type == rsa ]]; then
    __crypto_x509_rsa_verify_pkcs1_sha256 _csc_k1 _csc_k2 __CRYPTO_X509_CERT_SIG digest || verify_rc=$?
  elif [[ $__CRYPTO_X509_CERT_SIG_OID == 1.2.840.113549.1.1.10 && $__CRYPTO_X509_CERT_SIG_PSS == 1 && $issuer_type == rsa ]]; then
    __crypto_x509_rsa_verify_pss_sha256 _csc_k1 _csc_k2 __CRYPTO_X509_CERT_SIG digest || verify_rc=$?
  elif [[ ( $__CRYPTO_X509_CERT_SIG_OID == 1.2.840.10045.4.3.2 || $__CRYPTO_X509_CERT_SIG_OID == 1.2.840.10045.4.3.3 ) && $issuer_type == ec ]]; then
    if ((${#_csc_k1[@]}==32)); then
      local -a digest256=("${digest[@]:0:32}")
      __crypto_x509_ecdsa_verify_p256_sha256 _csc_k1 _csc_k2 __CRYPTO_X509_CERT_SIG digest256 || verify_rc=$?
    else
      __crypto_x509_ecdsa_verify _csc_k1 _csc_k2 __CRYPTO_X509_CERT_SIG digest || verify_rc=$?
    fi
  else
    X509_ERROR='certificate signature algorithm does not match issuer key type'; return 1
  fi
  [[ ${TLS_DEBUG:-0} != 1 ]] || printf 'certificate signature %s (%s) checked in %ds\n' "$__CRYPTO_X509_CERT_SIG_OID" "$issuer_type" "$((SECONDS-started))" >&2
  (( verify_rc == 0 ))
}

# Peer certificate list parser. Sets __CRYPTO_X509_PEER_HEX, with leaf at index zero.
__crypto_x509_tls_certificate_message() { # CERTIFICATE_BODY_ARRAY
  local -n _tcm_body=$1
  local context_len p list_len cert_len ext_len
  local -a cert_bytes=()
  __CRYPTO_X509_PEER_HEX=()
  ((${#_tcm_body[@]}>=4)) || { X509_ERROR='truncated TLS Certificate message'; return 1; }
  context_len=${_tcm_body[0]}; p=$((1+context_len))
  ((p+3<=${#_tcm_body[@]})) || return 1
  list_len=$(( (_tcm_body[p]<<16) | (_tcm_body[p+1]<<8) | _tcm_body[p+2] )); p=$((p+3))
  ((p+list_len==${#_tcm_body[@]} && list_len>0)) || { X509_ERROR='invalid TLS certificate list length'; return 1; }
  while ((p<${#_tcm_body[@]})); do
    ((p+3<=${#_tcm_body[@]})) || return 1
    cert_len=$(( (_tcm_body[p]<<16) | (_tcm_body[p+1]<<8) | _tcm_body[p+2] )); p=$((p+3))
    ((cert_len>0 && p+cert_len+2<=${#_tcm_body[@]})) || { X509_ERROR='truncated certificate in TLS Certificate message'; return 1; }
    cert_bytes=("${_tcm_body[@]:p:cert_len}"); p=$((p+cert_len))
    ext_len=$(( (_tcm_body[p]<<8) | _tcm_body[p+1] )); p=$((p+2))
    ((p+ext_len<=${#_tcm_body[@]})) || return 1
    local cert_hex
    data.bytes.tohex cert_bytes cert_hex || return 1
    __CRYPTO_X509_PEER_HEX+=("$cert_hex")
    p=$((p+ext_len))
  done
  ((${#__CRYPTO_X509_PEER_HEX[@]}>0))
}

# Fast extraction of Subject DER bytes (tag + length + value) without full certificate parsing.
__crypto_x509_cert_subject() { # DER_ARRAY OUT_SUBJECT_ARRAY
  local -n _cs_der=$1 _cs_sub=$2
  local tag off len next p tbs_start
  __crypto_x509_der_read _cs_der 0 tag off len next || return 1
  ((tag==48)) || return 1
  local -a cert=("${_cs_der[@]:off:len}")
  __crypto_x509_der_read cert 0 tag tbs_start len next || return 1
  ((tag==48)) || return 1
  local -a tbs=("${cert[@]:tbs_start:len}")
  p=0
  __crypto_x509_der_read tbs "$p" tag off len next || return 1
  ((tag==160)) && p=$next
  __crypto_x509_der_read tbs "$p" tag off len next || return 1; p=$next # serial
  __crypto_x509_der_read tbs "$p" tag off len next || return 1; p=$next # sigalg
  __crypto_x509_der_read tbs "$p" tag off len next || return 1; p=$next # issuer
  __crypto_x509_der_read tbs "$p" tag off len next || return 1; p=$next # validity
  __crypto_x509_der_read tbs "$p" tag off len next || return 1          # subject
  _cs_sub=("${tbs[@]:p:next-p}")
}

# Verify a peer chain to a PEM trust bundle, plus the leaf identity.
__crypto_x509_verify_peer_chain() { # HOST CA_BUNDLE
  local host=$1 ca_bundle=$2 depth=0 i match_index matched_peer_index=0 child_hex
  local issuer_type= saved_key1=() saved_key2=() leaf_key_type= leaf_key_curve=
  local -a leaf_rsa_n=() leaf_rsa_e=() leaf_ec_qx=() leaf_ec_qy=()
  local -a trust_b64=() child_der=() child_issuer=() parent_der=() parent_issuer=() saved_n=() saved_e=() saved_qx=() saved_qy=()
  ((${#__CRYPTO_X509_PEER_HEX[@]}>0)) || { X509_ERROR='server did not send a certificate'; return 1; }
  __crypto_x509_pem_read "$ca_bundle" trust_b64 || return 1
  data.bytes.fromhex "${__CRYPTO_X509_PEER_HEX[0]}" child_der || return 1
  __crypto_x509_cert_parse child_der || return 1
  leaf_key_type=$__CRYPTO_X509_KEY_TYPE; leaf_key_curve=$__CRYPTO_X509_KEY_CURVE
  leaf_rsa_n=("${__CRYPTO_X509_RSA_N[@]}"); leaf_rsa_e=("${__CRYPTO_X509_RSA_E[@]}")
  leaf_ec_qx=("${__CRYPTO_X509_EC_QX[@]}"); leaf_ec_qy=("${__CRYPTO_X509_EC_QY[@]}")
  __crypto_x509_cert_check_time_name "$host" || return 1
  if ((__CRYPTO_X509_HAS_EKU && !__CRYPTO_X509_SERVER_AUTH)); then X509_ERROR='certificate is not valid for server authentication'; return 1; fi
  if ((__CRYPTO_X509_HAS_KEY_USAGE && !__CRYPTO_X509_DIGITAL_SIGNATURE)); then X509_ERROR='certificate key usage does not permit digital signatures'; return 1; fi
  child_issuer=("${__CRYPTO_X509_CERT_ISSUER[@]}")
  child_hex=${__CRYPTO_X509_PEER_HEX[0]}
  while ((depth<9)); do
    # Prefer issuers sent by the server; only scan the CA bundle at the chain end.
    local found=0
    for ((i=1;i<${#__CRYPTO_X509_PEER_HEX[@]};i++)); do
      data.bytes.fromhex "${__CRYPTO_X509_PEER_HEX[i]}" parent_der || continue
      __crypto_x509_cert_parse parent_der || continue
      if [[ ${child_issuer[*]} == "${__CRYPTO_X509_CERT_SUBJECT[*]}" && $__CRYPTO_X509_CERT_CA == 1 && ( $__CRYPTO_X509_HAS_KEY_USAGE == 0 || $__CRYPTO_X509_KEY_CERT_SIGN == 1 ) ]]; then
        issuer_type=$__CRYPTO_X509_KEY_TYPE; saved_n=("${__CRYPTO_X509_RSA_N[@]}"); saved_e=("${__CRYPTO_X509_RSA_E[@]}")
        saved_qx=("${__CRYPTO_X509_EC_QX[@]}"); saved_qy=("${__CRYPTO_X509_EC_QY[@]}")
        parent_issuer=("${__CRYPTO_X509_CERT_ISSUER[@]}"); matched_peer_index=$i; found=1; break
      fi
    done
    if ((found)); then
      data.bytes.fromhex "$child_hex" child_der || return 1
      if [[ $issuer_type == rsa ]]; then __crypto_x509_cert_signature_check child_der rsa saved_n saved_e
      else __crypto_x509_cert_signature_check child_der ec saved_qx saved_qy; fi || { X509_ERROR='certificate chain signature verification failed'; return 1; }
      child_hex=${__CRYPTO_X509_PEER_HEX[matched_peer_index]}
      child_issuer=("${parent_issuer[@]}")
      depth=$((depth+1))
      continue
    fi

    # A trust anchor terminates the path; its own signature is not checked.
    match_index=-1
    local -a cand_subject=() needles=()
    local cand_hex
    # Only a certificate that contains the wanted name can have it as its Subject, and that
    # can be seen in its base64 text, so only such certificates are decoded.
    __crypto_x509_b64_needles child_issuer needles
    for ((i=0;i<${#trust_b64[@]};i++)); do
      [[ -z ${needles[0]} || ${trust_b64[i]} == *"${needles[0]}"* || ${trust_b64[i]} == *"${needles[1]}"* || ${trust_b64[i]} == *"${needles[2]}"* ]] || continue
      __crypto_x509_b64_hex "${trust_b64[i]}" cand_hex || continue
      data.bytes.fromhex "$cand_hex" parent_der || continue
      __crypto_x509_cert_subject parent_der cand_subject || continue
      if [[ ${child_issuer[*]} == "${cand_subject[*]}" ]]; then
        __crypto_x509_cert_parse parent_der || continue
        match_index=$i; break
      fi
    done
    ((match_index>=0)) || { X509_ERROR='certificate chain does not reach a supplied CA'; return 1; }
    issuer_type=$__CRYPTO_X509_KEY_TYPE; saved_n=("${__CRYPTO_X509_RSA_N[@]}"); saved_e=("${__CRYPTO_X509_RSA_E[@]}")
    saved_qx=("${__CRYPTO_X509_EC_QX[@]}"); saved_qy=("${__CRYPTO_X509_EC_QY[@]}")
    data.bytes.fromhex "$child_hex" child_der || return 1
    if [[ $issuer_type == rsa ]]; then __crypto_x509_cert_signature_check child_der rsa saved_n saved_e
    else __crypto_x509_cert_signature_check child_der ec saved_qx saved_qy; fi || { X509_ERROR='certificate chain signature verification failed'; return 1; }
    __CRYPTO_X509_KEY_TYPE=$leaf_key_type; __CRYPTO_X509_KEY_CURVE=$leaf_key_curve
    __CRYPTO_X509_RSA_N=("${leaf_rsa_n[@]}"); __CRYPTO_X509_RSA_E=("${leaf_rsa_e[@]}")
    __CRYPTO_X509_EC_QX=("${leaf_ec_qx[@]}"); __CRYPTO_X509_EC_QY=("${leaf_ec_qy[@]}")
    return 0
  done
  X509_ERROR='certificate chain is too deep'
  return 1
}

__crypto_x509_verify_certificate_verify() { # SCHEME MESSAGE_TRANSCRIPT HASH_SIGNATURE
  local scheme=$1
  local -n _vcv_transcript=$2 _vcv_sig=$3
  local -a th=() signed=() prefix=() checkhash=()
  local i
  crypto.hash.sha256 _vcv_transcript th
  for ((i=0;i<64;i++)); do prefix+=(32); done
  local -a ctx=()
  local s='TLS 1.3, server CertificateVerify'
  local j cp
  for ((j=0;j<${#s};j++)); do printf -v cp '%d' "'${s:j:1}"; ctx+=("$cp"); done
  signed=("${prefix[@]}" "${ctx[@]}" 0 "${th[@]}")
  crypto.hash.sha256 signed checkhash
  case $scheme in
    2052) __crypto_x509_rsa_verify_pss_sha256 __CRYPTO_X509_RSA_N __CRYPTO_X509_RSA_E _vcv_sig checkhash ;;
    1025) __crypto_x509_rsa_verify_pkcs1_sha256 __CRYPTO_X509_RSA_N __CRYPTO_X509_RSA_E _vcv_sig checkhash ;;
    1027) __crypto_x509_ecdsa_verify_p256_sha256 __CRYPTO_X509_EC_QX __CRYPTO_X509_EC_QY _vcv_sig checkhash ;;
    1283)
      local -a checkhash384=()
      crypto.hash.sha384 _vcv_transcript th
      local -a signed384=()
      signed384=()
      for ((i=0;i<64;i++)); do signed384+=(32); done
      s='TLS 1.3, server CertificateVerify'
      for ((j=0;j<${#s};j++)); do printf -v cp '%d' "'${s:j:1}"; signed384+=("$cp"); done
      signed384+=(0 "${th[@]}")
      crypto.hash.sha384 signed384 checkhash384
      if ((${#__CRYPTO_X509_EC_QX[@]}==32)); then
        local -a checkhash256=("${checkhash384[@]:0:32}")
        __crypto_x509_ecdsa_verify_p256_sha256 __CRYPTO_X509_EC_QX __CRYPTO_X509_EC_QY _vcv_sig checkhash256
      else
        __crypto_x509_ecdsa_verify __CRYPTO_X509_EC_QX __CRYPTO_X509_EC_QY _vcv_sig checkhash384
      fi ;;
    *) X509_ERROR="unsupported TLS CertificateVerify signature scheme $scheme"; return 1 ;;
  esac
}



# crypto.x509.verify HOST CABUNDLE CHAINFILE   check the PEM certificate chain in CHAINFILE (the server's
# certificate first) for HOST against the trust anchors in CABUNDLE (PEM).  Status 0 when it is valid,
# 1 when not (X509_ERROR says why), 2 for not exactly three arguments.
__crypto_x509_verify() {
  [[ $# -eq 3 ]] || return 2
  X509_ERROR=
  [[ -r $3 ]] || { X509_ERROR="cannot read $3"; return 1; }
  __crypto_x509_pem_bundle "$3" __CRYPTO_X509_PEER_HEX || { X509_ERROR=${X509_ERROR:-"no certificates in $3"}; return 1; }
  (( ${#__CRYPTO_X509_PEER_HEX[@]} > 0 )) || { X509_ERROR="no certificates in $3"; return 1; }
  __crypto_x509_verify_peer_chain "$1" "$2"
}
