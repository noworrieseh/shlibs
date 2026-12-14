# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.local

# See _common.  bash 4.3+: the certificate checks behind crypto.x509.* (internal; the public functions
# are one default file each).  From bashcurl's bash_cert.sh, a bounded X.509 profile in pure bash: DER
# parsing, chain building to a PEM trust bundle (matched by Subject, then fully parsed), name and time
# checks; the signatures themselves are crypto.sig's.  Errors in X509_ERROR.
# Every bash: 3.2 to 4.2 run the versions of the nameref functions at the end of this file.

shlibs.import data.bytes.fromhex data.bytes.tohex data.bytes.eq_fast data.bytes.tostr \
  data.map.clear data.map.set crypto.hash.sha256.bytes crypto.hash.sha384.bytes \
  crypto.asn1.der_read crypto.asn1.oid_text crypto.sig.ecdsa crypto.sig.rsa_pkcs1 crypto.sig.rsa_pss \
  str.lower time.now time.epochutc net.ip.tohex \
  data.array.clear data.array.fill data.array.length data.array.slice data.array.local

X509_ERROR=
# (bash 4.3+: an associative array; bash 3.2 to 4.2 use __CRYPTO_X509_B64, at the end of this file)
if ! shlibs.bashbefore 4 3; then
declare -Ag __CRYPTO_X509_BASE64_INDEX=()
if ((${#__CRYPTO_X509_BASE64_INDEX[@]}==0)); then
  _bcert_b64_alphabet='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
  for ((_bcert_b64_i=0;_bcert_b64_i<64;_bcert_b64_i++)); do
    __CRYPTO_X509_BASE64_INDEX[${_bcert_b64_alphabet:_bcert_b64_i:1}]=$_bcert_b64_i
  done
  unset _bcert_b64_alphabet _bcert_b64_i
fi
fi

# Accept the bounded SHA-256 RSASSA-PSS X.509 profile: MGF1/SHA-256,
# 32-byte salt, trailerField 1. Parameters outside this profile fail closed.
__crypto_x509_cert_pss_params_supported() { # ALGORITHM_IDENTIFIER_CONTENTS
  local -n _psp_alg=$1
  local _psp_tag _psp_off _psp_len _psp_next _psp_oid _psp_pos=0 _psp_field_next _psp_inner_oid
  data.array.local _psp_params=() _psp_hashalg=() _psp_mgf=() _psp_mgfparam=() _psp_integer=()
  crypto.asn1.der_read _psp_alg 0 _psp_tag _psp_off _psp_len _psp_next || return 1
  (( _psp_tag==48 )) || return 1
  _psp_params=("${_psp_alg[@]:_psp_off:_psp_len}")
  crypto.asn1.der_read _psp_params 0 _psp_tag _psp_off _psp_len _psp_next || return 1
  (( _psp_tag==6 )) || return 1
  crypto.asn1.oid_text _psp_params "$_psp_off" "$_psp_len" _psp_oid || return 1
  [[ $_psp_oid == 1.2.840.113549.1.1.10 ]] || return 1
  _psp_pos=$_psp_next
  crypto.asn1.der_read _psp_params "$_psp_pos" _psp_tag _psp_off _psp_len _psp_next || return 1
  (( _psp_tag==48 && _psp_next==${#_psp_params[@]} )) || return 1
  data.array.local _psp_fields=("${_psp_params[@]:_psp_off:_psp_len}")
  _psp_pos=0
  # hashAlgorithm [0] EXPLICIT AlgorithmIdentifier(SHA-256)
  crypto.asn1.der_read _psp_fields "$_psp_pos" _psp_tag _psp_off _psp_len _psp_next || return 1
  (( _psp_tag==160 )) || return 1
  _psp_field_next=$_psp_next
  _psp_hashalg=("${_psp_fields[@]:_psp_off:_psp_len}")
  crypto.asn1.der_read _psp_hashalg 0 _psp_tag _psp_off _psp_len _psp_next || return 1
  (( _psp_tag==48 )) || return 1
  data.array.local _psp_hash_id=("${_psp_hashalg[@]:_psp_off:_psp_len}")
  crypto.asn1.der_read _psp_hash_id 0 _psp_tag _psp_off _psp_len _psp_next || return 1
  (( _psp_tag==6 )) || return 1
  crypto.asn1.oid_text _psp_hash_id "$_psp_off" "$_psp_len" _psp_inner_oid || return 1
  [[ $_psp_inner_oid == 2.16.840.1.101.3.4.2.1 ]] || return 1
  _psp_pos=$_psp_next
  if ((_psp_pos<${#_psp_hash_id[@]})); then
    crypto.asn1.der_read _psp_hash_id "$_psp_pos" _psp_tag _psp_off _psp_len _psp_next || return 1
    (( _psp_tag==5 && _psp_len==0 && _psp_next==${#_psp_hash_id[@]} )) || return 1
  fi
  # maskGenAlgorithm [1] EXPLICIT AlgorithmIdentifier(MGF1, SHA-256)
  _psp_pos=$_psp_field_next
  crypto.asn1.der_read _psp_fields "$_psp_pos" _psp_tag _psp_off _psp_len _psp_next || return 1
  (( _psp_tag==161 )) || return 1
  _psp_field_next=$_psp_next
  _psp_mgf=("${_psp_fields[@]:_psp_off:_psp_len}")
  crypto.asn1.der_read _psp_mgf 0 _psp_tag _psp_off _psp_len _psp_next || return 1
  (( _psp_tag==48 )) || return 1
  data.array.local _psp_mgf_id=("${_psp_mgf[@]:_psp_off:_psp_len}")
  crypto.asn1.der_read _psp_mgf_id 0 _psp_tag _psp_off _psp_len _psp_next || return 1
  (( _psp_tag==6 )) || return 1
  crypto.asn1.oid_text _psp_mgf_id "$_psp_off" "$_psp_len" _psp_inner_oid || return 1
  [[ $_psp_inner_oid == 1.2.840.113549.1.1.8 ]] || return 1
  crypto.asn1.der_read _psp_mgf_id "$_psp_next" _psp_tag _psp_off _psp_len _psp_next || return 1
  (( _psp_tag==48 && _psp_next==${#_psp_mgf_id[@]} )) || return 1
  _psp_mgfparam=("${_psp_mgf_id[@]:_psp_off:_psp_len}")
  crypto.asn1.der_read _psp_mgfparam 0 _psp_tag _psp_off _psp_len _psp_next || return 1
  (( _psp_tag==6 )) || return 1
  crypto.asn1.oid_text _psp_mgfparam "$_psp_off" "$_psp_len" _psp_inner_oid || return 1
  [[ $_psp_inner_oid == 2.16.840.1.101.3.4.2.1 ]] || return 1
  _psp_pos=$_psp_next
  if ((_psp_pos<${#_psp_mgfparam[@]})); then
    crypto.asn1.der_read _psp_mgfparam "$_psp_pos" _psp_tag _psp_off _psp_len _psp_next || return 1
    (( _psp_tag==5 && _psp_len==0 && _psp_next==${#_psp_mgfparam[@]} )) || return 1
  fi
  # saltLength [2] EXPLICIT INTEGER 32; optional trailerField must be 1.
  _psp_pos=$_psp_field_next
  crypto.asn1.der_read _psp_fields "$_psp_pos" _psp_tag _psp_off _psp_len _psp_next || return 1
  (( _psp_tag==162 )) || return 1
  _psp_field_next=$_psp_next
  _psp_integer=("${_psp_fields[@]:_psp_off:_psp_len}")
  crypto.asn1.der_read _psp_integer 0 _psp_tag _psp_off _psp_len _psp_next || return 1
  (( _psp_tag==2 && _psp_len==1 && _psp_integer[_psp_off]==32 )) || return 1
  _psp_pos=$_psp_field_next
  if ((_psp_pos<${#_psp_fields[@]})); then
    crypto.asn1.der_read _psp_fields "$_psp_pos" _psp_tag _psp_off _psp_len _psp_next || return 1
    (( _psp_tag==163 )) || return 1
    _psp_field_next=$_psp_next
    _psp_integer=("${_psp_fields[@]:_psp_off:_psp_len}")
    crypto.asn1.der_read _psp_integer 0 _psp_tag _psp_off _psp_len _psp_next || return 1
    (( _psp_tag==2 && _psp_len==1 && _psp_integer[_psp_off]==1 && _psp_next==${#_psp_integer[@]} )) || return 1
    _psp_pos=$_psp_field_next
  fi
  ((_psp_pos==${#_psp_fields[@]}))
}

# __crypto_x509_ascii_from_bytes ARRAY OUT   the bytes as text; status 1 unless all are printable ASCII
__crypto_x509_ascii_from_bytes() {
  local -n _af_a=$1
  local _af_i
  for ((_af_i = 0; _af_i < ${#_af_a[@]}; _af_i++)); do ((_af_a[_af_i] >= 32 && _af_a[_af_i] <= 126)) || return 1; done
  data.bytes.tostr "$1" "$2"
}

# __crypto_x509_time_to_epoch TEXT OUT   UTCTime (YYMMDDHHMMSSZ, 1950 to 2049) or GeneralizedTime
# (YYYYMMDDHHMMSSZ) as UTC epoch seconds
__crypto_x509_time_to_epoch() {
  local _te_v=$1 _te_y
  if [[ $_te_v =~ ^[0-9]{12}Z$ ]]; then
    _te_y=$((10#${_te_v:0:2})); if ((_te_y < 50)); then _te_y=$((_te_y + 2000)); else _te_y=$((_te_y + 1900)); fi
    _te_v=${_te_v:2}
  elif [[ $_te_v =~ ^[0-9]{14}Z$ ]]; then
    _te_y=$((10#${_te_v:0:4})); _te_v=${_te_v:4}
  else
    return 1
  fi
  time.epochutc "$_te_y" "$((10#${_te_v:0:2}))" "$((10#${_te_v:2:2}))" "$((10#${_te_v:4:2}))" "$((10#${_te_v:6:2}))" "$((10#${_te_v:8:2}))" "$2"
}

# __crypto_x509_cert_parse DER_ARRAY   parse a DER certificate into the __CRYPTO_X509_* fields
# (internal: crypto.x509.parse copies them into a map).  Unknown critical extensions are rejected;
# the public keys supported are RSA and EC on P-256 and P-384.
__crypto_x509_cert_parse() { # DER_ARRAY
  local -n _cp_der=$1
  local tag off len next p outer_end tbs_start tbs_end serial_start sigalg_start issuer_start issuer_end spkialg_end
  local validity_start validity_end subject_start subject_end spki_start spki_end ext_off ext_len ext_next
  local oid critical ca=0 ext_usage=0 digital_sig=0 key_cert_sign=0 server_auth=0
  data.array.local cert=() tbs=() alg=() sigalg_der=() tbs_sigalg_der=() valid=() rsa=() spki=() bit=() san=() bc=() extseq=() ext=() val=()
  data.array.local modbytes=() expbytes=() ecpoint=() curvealg=()
  crypto.asn1.der_read _cp_der 0 tag off len next || { X509_ERROR='invalid DER certificate'; return 1; }
  ((tag==48 && next==${#_cp_der[@]})) || { X509_ERROR='certificate must be one DER sequence'; return 1; }
  cert=("${_cp_der[@]:off:len}")
  crypto.asn1.der_read cert 0 tag tbs_start len tbs_end || return 1
  ((tag==48)) || return 1
  tbs=("${cert[@]:tbs_start:len}")
  p=$tbs_end
  crypto.asn1.der_read cert "$p" tag off len next || return 1
  ((tag==48)) || return 1
  alg=("${cert[@]:off:len}")
  sigalg_der=("${cert[@]:p:$((next-p))}")
  crypto.asn1.der_read cert "$next" tag off len outer_end || return 1
  ((tag==3 && len>1 && cert[off]==0)) || return 1
  __CRYPTO_X509_CERT_SIG=("${cert[@]:$((off+1)):$((len-1))}")
  crypto.asn1.der_read alg 0 tag off len next || return 1
  crypto.asn1.oid_text alg "$off" "$len" __CRYPTO_X509_CERT_SIG_OID || return 1
  __CRYPTO_X509_CERT_SIG_PSS=0
  case $__CRYPTO_X509_CERT_SIG_OID in
    1.2.840.113549.1.1.5|1.2.840.113549.1.1.11|1.2.840.113549.1.1.12|1.2.840.10045.4.3.2|1.2.840.10045.4.3.3) ;;
    1.2.840.113549.1.1.10)
      __crypto_x509_cert_pss_params_supported sigalg_der || { X509_ERROR='unsupported RSASSA-PSS certificate parameters'; return 1; }
      __CRYPTO_X509_CERT_SIG_PSS=1 ;;
    *) X509_ERROR="unsupported certificate signature OID $__CRYPTO_X509_CERT_SIG_OID"; return 1 ;;
  esac
  __CRYPTO_X509_CERT_TBS=("${cert[@]:0:tbs_end}")
  p=0; crypto.asn1.der_read tbs "$p" tag off len next || return 1
  ((tag==160)) && p=$next
  crypto.asn1.der_read tbs "$p" tag off len next || return 1; ((tag==2)) || return 1; __CRYPTO_X509_CERT_SERIAL=("${tbs[@]:off:len}"); p=$next
  sigalg_start=$p
  crypto.asn1.der_read tbs "$p" tag off len next || return 1; ((tag==48)) || return 1
  tbs_sigalg_der=("${tbs[@]:sigalg_start:$((next-sigalg_start))}")
  data.bytes.eq_fast sigalg_der tbs_sigalg_der || { X509_ERROR='certificate signature algorithms do not match'; return 1; }
  data.array.local tbsalg=("${tbs[@]:$off:$len}")
  p=$next
  crypto.asn1.der_read tbsalg 0 tag off len next || return 1
  crypto.asn1.oid_text tbsalg "$off" "$len" oid || return 1
  [[ $oid == "$__CRYPTO_X509_CERT_SIG_OID" ]] || return 1
  issuer_start=$p
  crypto.asn1.der_read tbs "$p" tag off len next || return 1; ((tag==48)) || return 1
  issuer_end=$next; p=$next; validity_start=$p
  crypto.asn1.der_read tbs "$p" tag off len next || return 1; ((tag==48)) || return 1
  validity_end=$next; valid=("${tbs[@]:$off:$len}")
  crypto.asn1.der_read valid 0 tag off len next || return 1
  local time_tag=$tag time_text
  data.array.local timebytes=("${valid[@]:$off:$len}")
  __crypto_x509_ascii_from_bytes timebytes time_text || return 1
  __crypto_x509_time_to_epoch "$time_text" __CRYPTO_X509_NOT_BEFORE || return 1
  crypto.asn1.der_read valid "$next" tag off len next || return 1
  time_tag=$tag; timebytes=("${valid[@]:$off:$len}")
  __crypto_x509_ascii_from_bytes timebytes time_text || return 1
  __crypto_x509_time_to_epoch "$time_text" __CRYPTO_X509_NOT_AFTER || return 1
  p=$validity_end; subject_start=$p
  crypto.asn1.der_read tbs "$p" tag off len next || return 1; ((tag==48)) || return 1
  subject_end=$next; p=$next; spki_start=$p
  crypto.asn1.der_read tbs "$p" tag off len next || return 1; ((tag==48)) || return 1
  spki_end=$next; spki=("${tbs[@]:$off:$len}")
  crypto.asn1.der_read spki 0 tag off len next || return 1; ((tag==48)) || return 1
  spkialg_end=$next
  data.array.local spkialg=("${spki[@]:$off:$len}")
  crypto.asn1.der_read spkialg 0 tag off len next || return 1
  crypto.asn1.oid_text spkialg "$off" "$len" __CRYPTO_X509_KEY_OID || return 1
  __CRYPTO_X509_KEY_TYPE=
  __CRYPTO_X509_KEY_CURVE=
  if [[ $__CRYPTO_X509_KEY_OID == 1.2.840.113549.1.1.1 ]]; then
    __CRYPTO_X509_KEY_TYPE=rsa
  elif [[ $__CRYPTO_X509_KEY_OID == 1.2.840.10045.2.1 ]]; then
    __CRYPTO_X509_KEY_TYPE=ec
    crypto.asn1.der_read spkialg "$next" tag off len next || return 1
    crypto.asn1.oid_text spkialg "$off" "$len" oid || return 1
    case $oid in
      1.2.840.10045.3.1.7) __CRYPTO_X509_KEY_CURVE=p256 ;;
      1.3.132.0.34) __CRYPTO_X509_KEY_CURVE=p384 ;;
      *) X509_ERROR="unsupported EC curve $oid"; return 1 ;;
    esac
  else
    X509_ERROR="unsupported certificate public-key OID $__CRYPTO_X509_KEY_OID"; return 1
  fi
  crypto.asn1.der_read spki "$spkialg_end" tag off len next || return 1; ((tag==3 && len>1 && spki[off]==0)) || return 1
  bit=("${spki[@]:$((off+1)):$((len-1))}")
  if [[ $__CRYPTO_X509_KEY_TYPE == rsa ]]; then
    crypto.asn1.der_read bit 0 tag off len next || return 1; ((tag==48)) || return 1
    rsa=("${bit[@]:$off:$len}")
    crypto.asn1.der_read rsa 0 tag off len next || return 1; ((tag==2)) || return 1
    modbytes=("${rsa[@]:$off:$len}"); [[ ${modbytes[0]} == 0 ]] && modbytes=("${modbytes[@]:1}")
    crypto.asn1.der_read rsa "$next" tag off len next || return 1; ((tag==2)) || return 1
    expbytes=("${rsa[@]:$off:$len}"); [[ ${expbytes[0]} == 0 ]] && expbytes=("${expbytes[@]:1}")
    __CRYPTO_X509_RSA_N=("${modbytes[@]}"); __CRYPTO_X509_RSA_E=("${expbytes[@]}")
    __CRYPTO_X509_EC_QX=(); __CRYPTO_X509_EC_QY=()
  else
    local ec_width
    case $__CRYPTO_X509_KEY_CURVE in p256) ec_width=32 ;; p384) ec_width=48 ;; *) return 1 ;; esac
    ((${#bit[@]}==1+ec_width*2 && bit[0]==4)) || { X509_ERROR='invalid or unsupported EC public point'; return 1; }
    __CRYPTO_X509_EC_QX=("${bit[@]:1:ec_width}"); __CRYPTO_X509_EC_QY=("${bit[@]:1+ec_width:ec_width}")
    __CRYPTO_X509_RSA_N=(); __CRYPTO_X509_RSA_E=()
  fi
  __CRYPTO_X509_CERT_ISSUER=("${tbs[@]:issuer_start:issuer_end-issuer_start}")
  __CRYPTO_X509_CERT_SUBJECT=("${tbs[@]:subject_start:subject_end-subject_start}")
  __CRYPTO_X509_CERT_DER=("${_cp_der[@]}")
  __CRYPTO_X509_CERT_CA=0; __CRYPTO_X509_DNS_NAMES=(); __CRYPTO_X509_IP_NAMES=(); __CRYPTO_X509_SAN_PRESENT=0
  __CRYPTO_X509_HAS_KEY_USAGE=0; __CRYPTO_X509_DIGITAL_SIGNATURE=0; __CRYPTO_X509_KEY_CERT_SIGN=0; __CRYPTO_X509_HAS_EKU=0; __CRYPTO_X509_SERVER_AUTH=0
  # Extensions are optional and follow SubjectPublicKeyInfo.
  p=$spki_end
  if ((p<${#tbs[@]})); then
    crypto.asn1.der_read tbs "$p" tag off len next || return 1
    ((tag==163)) || { X509_ERROR='unsupported optional TBSCertificate field'; return 1; }
    extseq=("${tbs[@]:$off:$len}")
    crypto.asn1.der_read extseq 0 tag off len next || return 1; ((tag==48)) || return 1
    ext=("${extseq[@]:$off:$len}"); p=0
    while ((p<${#ext[@]})); do
      crypto.asn1.der_read ext "$p" tag off len next || return 1; ((tag==48)) || return 1
      data.array.local oneext=("${ext[@]:$off:$len}"); p=$next
      crypto.asn1.der_read oneext 0 tag off len next || return 1; ((tag==6)) || return 1
      crypto.asn1.oid_text oneext "$off" "$len" oid || return 1
      local q=$next is_critical=0
      crypto.asn1.der_read oneext "$q" tag off len next || return 1
      if ((tag==1)); then ((oneext[off]!=0)) && is_critical=1; q=$next; crypto.asn1.der_read oneext "$q" tag off len next || return 1; fi
      ((tag==4)) || return 1
      val=("${oneext[@]:$off:$len}")
      case $oid in
        2.5.29.19)
          crypto.asn1.der_read val 0 tag off len next || return 1; ((tag==48)) || return 1
          bc=("${val[@]:$off:$len}")
          if ((${#bc[@]})); then
            crypto.asn1.der_read bc 0 tag off len next || return 1
            if ((tag==1)); then ((bc[off]!=0)) && __CRYPTO_X509_CERT_CA=1; fi
          fi ;;
        2.5.29.17)
          __CRYPTO_X509_SAN_PRESENT=1
          crypto.asn1.der_read val 0 tag off len next || return 1; ((tag==48)) || return 1
          san=("${val[@]:$off:$len}"); q=0
          while ((q<${#san[@]})); do
            crypto.asn1.der_read san "$q" tag off len next || return 1
            data.array.local namebytes=("${san[@]:$off:$len}")
            local name iphex
            if ((tag==130)); then __crypto_x509_ascii_from_bytes namebytes name && [[ -n $name && $name != *' '* ]] || { X509_ERROR='invalid DNS name in certificate subjectAltName'; return 1; }; __CRYPTO_X509_DNS_NAMES+=("$name")
            elif ((tag==135 && (len==4 || len==16))); then local iphex; data.bytes.tohex namebytes iphex; __CRYPTO_X509_IP_NAMES+=("$iphex")
            fi
            q=$next
          done ;;
        2.5.29.15)
          __CRYPTO_X509_HAS_KEY_USAGE=1
          crypto.asn1.der_read val 0 tag off len next || return 1
          ((tag==3 && len>=2 && val[off]<=7)) || return 1
          (( val[off+1] & 128 )) && __CRYPTO_X509_DIGITAL_SIGNATURE=1
          (( len>=2 && (val[off+1] & 4) )) && __CRYPTO_X509_KEY_CERT_SIGN=1 ;;
        2.5.29.37)
          __CRYPTO_X509_HAS_EKU=1
          crypto.asn1.der_read val 0 tag off len next || return 1; ((tag==48)) || return 1
          data.array.local eku_seq=("${val[@]:$off:$len}") eku_oid=()
          q=0
          while ((q<${#eku_seq[@]})); do
            crypto.asn1.der_read eku_seq "$q" tag off len next || return 1; ((tag==6)) || return 1
            crypto.asn1.oid_text eku_seq "$off" "$len" oid || return 1
            [[ $oid == 1.3.6.1.5.5.7.3.1 ]] && __CRYPTO_X509_SERVER_AUTH=1
            q=$next
          done ;;
        *) ((is_critical==0)) || { X509_ERROR="unsupported critical certificate extension $oid"; return 1; } ;;
      esac
    done
  fi
  X509_ERROR=
}

# __crypto_x509_tomap MAP   the fields __crypto_x509_cert_parse read last into the data.map MAP (emptied
# first): what crypto.x509.parse documents
__crypto_x509_tomap() {
  local _tm_m=$1 _tm_h IFS=' '
  data.map.clear "$_tm_m" || return 1
  data.bytes.tohex __CRYPTO_X509_CERT_SUBJECT _tm_h; data.map.set "$_tm_m" subject "$_tm_h"
  data.bytes.tohex __CRYPTO_X509_CERT_ISSUER _tm_h; data.map.set "$_tm_m" issuer "$_tm_h"
  data.bytes.tohex __CRYPTO_X509_CERT_SERIAL _tm_h; data.map.set "$_tm_m" serial "$_tm_h"
  data.bytes.tohex __CRYPTO_X509_CERT_TBS _tm_h; data.map.set "$_tm_m" tbs "$_tm_h"
  data.bytes.tohex __CRYPTO_X509_CERT_SIG _tm_h; data.map.set "$_tm_m" sig "$_tm_h"
  data.map.set "$_tm_m" sig_alg "$__CRYPTO_X509_CERT_SIG_OID"
  data.map.set "$_tm_m" key_alg "$__CRYPTO_X509_KEY_OID"
  data.map.set "$_tm_m" key_type "$__CRYPTO_X509_KEY_TYPE"
  data.map.set "$_tm_m" key_curve "$__CRYPTO_X509_KEY_CURVE"
  _tm_h=; ((${#__CRYPTO_X509_RSA_N[@]} == 0)) || data.bytes.tohex __CRYPTO_X509_RSA_N _tm_h; data.map.set "$_tm_m" rsa_n "$_tm_h"
  _tm_h=; ((${#__CRYPTO_X509_RSA_E[@]} == 0)) || data.bytes.tohex __CRYPTO_X509_RSA_E _tm_h; data.map.set "$_tm_m" rsa_e "$_tm_h"
  _tm_h=; ((${#__CRYPTO_X509_EC_QX[@]} == 0)) || data.bytes.tohex __CRYPTO_X509_EC_QX _tm_h; data.map.set "$_tm_m" ec_x "$_tm_h"
  _tm_h=; ((${#__CRYPTO_X509_EC_QY[@]} == 0)) || data.bytes.tohex __CRYPTO_X509_EC_QY _tm_h; data.map.set "$_tm_m" ec_y "$_tm_h"
  data.map.set "$_tm_m" not_before "$__CRYPTO_X509_NOT_BEFORE"
  data.map.set "$_tm_m" not_after "$__CRYPTO_X509_NOT_AFTER"
  data.map.set "$_tm_m" dns "${__CRYPTO_X509_DNS_NAMES[*]}"
  data.map.set "$_tm_m" ip "${__CRYPTO_X509_IP_NAMES[*]}"
  data.map.set "$_tm_m" san "$__CRYPTO_X509_SAN_PRESENT"
  data.map.set "$_tm_m" ca "$__CRYPTO_X509_CERT_CA"
  data.map.set "$_tm_m" key_usage "$__CRYPTO_X509_HAS_KEY_USAGE"
  data.map.set "$_tm_m" digital_signature "$__CRYPTO_X509_DIGITAL_SIGNATURE"
  data.map.set "$_tm_m" key_cert_sign "$__CRYPTO_X509_KEY_CERT_SIGN"
  data.map.set "$_tm_m" eku "$__CRYPTO_X509_HAS_EKU"
  data.map.set "$_tm_m" server_auth "$__CRYPTO_X509_SERVER_AUTH"
}

# PEM certificate bundles, using only Bash.
# __crypto_x509_pem_b64 FILE OUT_B64_ARRAY   one element per certificate: its base64 text, checked for
# alphabet and length but not decoded (a CA bundle has over a hundred certificates and a chain
# needs one of them: see __crypto_x509_verify_peer_chain).
__crypto_x509_pem_b64() { # FILE OUT_B64_ARRAY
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

# __crypto_x509_pem_hex FILE OUT_HEX_ARRAY   every certificate of FILE, decoded: DER as hex
__crypto_x509_pem_hex() { # FILE OUT_HEX_ARRAY
  local -n _pem_out=$2
  data.array.local _pem_b64=()
  local _pem_e _pem_hex
  _pem_out=()
  __crypto_x509_pem_b64 "$1" _pem_b64 || return 1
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

# __crypto_x509_cert_check_time_name HOST   the certificate __crypto_x509_cert_parse read last: now
# within its validity period, and HOST one of its names
__crypto_x509_cert_check_time_name() {
  local _ct_now IFS=' '
  time.now _ct_now || :
  _ct_now=$((_ct_now / 1000000))
  (( _ct_now >= __CRYPTO_X509_NOT_BEFORE && _ct_now <= __CRYPTO_X509_NOT_AFTER )) || { X509_ERROR='certificate is outside its validity period'; return 1; }
  __crypto_x509_name_match "$1" "${__CRYPTO_X509_DNS_NAMES[*]}" "${__CRYPTO_X509_IP_NAMES[*]}" "$__CRYPTO_X509_SAN_PRESENT"
}

# __crypto_x509_name_match HOST DNS_NAMES IP_NAMES SAN   HOST against a certificate's subjectAltName:
# DNS_NAMES and IP_NAMES space-separated (the IP addresses as hex, net.ip.tohex), SAN 1 when the
# certificate has the extension.  An IP address matches only an IP name, any other HOST only a DNS
# name (RFC 6125: the common name is not used).  Status 1 with X509_ERROR when nothing matches.
__crypto_x509_name_match() {
  local _nm_host _nm_ip _nm_n IFS=' ' _nm_re='^[0-9]+([.][0-9]+){3}$'   # in a variable: bash 3.2.0 cannot parse the group inline
  str.lower "$1" _nm_host
  if [[ $_nm_host == *:* || $_nm_host =~ $_nm_re ]]; then
    net.ip.tohex "$_nm_host" _nm_ip || { X509_ERROR='invalid IP address in URL'; return 1; }
    for _nm_n in $3; do str.lower "$_nm_n" _nm_n; [[ $_nm_n == "$_nm_ip" ]] && return 0; done
  else
    (( ${4:-0} )) || { X509_ERROR='certificate has no subjectAltName'; return 1; }
    for _nm_n in $2; do __crypto_x509_dns_match "$_nm_host" "$_nm_n" && return 0; done
  fi
  X509_ERROR='certificate hostname does not match'
  return 1
}

# __crypto_x509_cert_signature_check CHILD_DER ISSUER_KEY_TYPE ISSUER_KEY_1 ISSUER_KEY_2   parse the
# child certificate and check its signature with the issuer's key: rsa N E, or ec X Y (byte arrays)
__crypto_x509_cert_signature_check() {
  local -n _csc_der=$1 _csc_k1=$3 _csc_k2=$4
  local _csc_type=$2 _csc_started=$SECONDS _csc_rc=0
  data.array.local _csc_digest=()
  __crypto_x509_cert_parse _csc_der || return 1
  # SHA-384 for ecdsa-with-SHA384 and sha384WithRSAEncryption, else SHA-256
  if [[ $__CRYPTO_X509_CERT_SIG_OID == 1.2.840.10045.4.3.3 || $__CRYPTO_X509_CERT_SIG_OID == 1.2.840.113549.1.1.12 ]]; then
    crypto.hash.sha384.bytes __CRYPTO_X509_CERT_TBS _csc_digest
  else
    crypto.hash.sha256.bytes __CRYPTO_X509_CERT_TBS _csc_digest
  fi
  if [[ ( $__CRYPTO_X509_CERT_SIG_OID == 1.2.840.113549.1.1.11 || $__CRYPTO_X509_CERT_SIG_OID == 1.2.840.113549.1.1.12 ) && $_csc_type == rsa ]]; then
    crypto.sig.rsa_pkcs1 _csc_k1 _csc_k2 __CRYPTO_X509_CERT_SIG _csc_digest || _csc_rc=1
  elif [[ $__CRYPTO_X509_CERT_SIG_OID == 1.2.840.113549.1.1.10 && $__CRYPTO_X509_CERT_SIG_PSS == 1 && $_csc_type == rsa ]]; then
    crypto.sig.rsa_pss _csc_k1 _csc_k2 __CRYPTO_X509_CERT_SIG _csc_digest || _csc_rc=1
  elif [[ ( $__CRYPTO_X509_CERT_SIG_OID == 1.2.840.10045.4.3.2 || $__CRYPTO_X509_CERT_SIG_OID == 1.2.840.10045.4.3.3 ) && $_csc_type == ec ]]; then
    crypto.sig.ecdsa _csc_k1 _csc_k2 __CRYPTO_X509_CERT_SIG _csc_digest || _csc_rc=1
  else
    X509_ERROR='certificate signature algorithm does not match issuer key type'; return 1
  fi
  [[ ${TLS_DEBUG:-0} != 1 ]] || printf 'certificate signature %s (%s) checked in %ds\n' "$__CRYPTO_X509_CERT_SIG_OID" "$_csc_type" "$((SECONDS-_csc_started))" >&2
  (( _csc_rc == 0 ))
}

# Fast extraction of Subject DER bytes (tag + length + value) without full certificate parsing.
__crypto_x509_cert_subject() { # DER_ARRAY OUT_SUBJECT_ARRAY
  local -n _cs_der=$1 _cs_sub=$2
  local tag off len next p tbs_start
  crypto.asn1.der_read _cs_der 0 tag off len next || return 1
  ((tag==48)) || return 1
  data.array.local cert=("${_cs_der[@]:off:len}")
  crypto.asn1.der_read cert 0 tag tbs_start len next || return 1
  ((tag==48)) || return 1
  data.array.local tbs=("${cert[@]:tbs_start:len}")
  p=0
  crypto.asn1.der_read tbs "$p" tag off len next || return 1
  ((tag==160)) && p=$next
  crypto.asn1.der_read tbs "$p" tag off len next || return 1; p=$next # serial
  crypto.asn1.der_read tbs "$p" tag off len next || return 1; p=$next # sigalg
  crypto.asn1.der_read tbs "$p" tag off len next || return 1; p=$next # issuer
  crypto.asn1.der_read tbs "$p" tag off len next || return 1; p=$next # validity
  crypto.asn1.der_read tbs "$p" tag off len next || return 1          # subject
  _cs_sub=("${tbs[@]:p:next-p}")
}

# Verify a peer chain to a PEM trust bundle, plus the leaf identity.
# __crypto_x509_verify_peer_chain HOST CA_BUNDLE CHAIN [LEAFMAP]   CHAIN: native array of DER as hex, the
# leaf first.  The leaf's fields go to the data.map LEAFMAP, when given, once it is parsed.
__crypto_x509_verify_peer_chain() { # HOST CA_BUNDLE CHAIN [LEAFMAP]
  local -n _vp_chain=$3
  local host=$1 ca_bundle=$2 depth=0 i match_index matched_peer_index=0 child_hex used=' 0 '
  local issuer_type=
  data.array.local trust_b64=() child_der=() child_issuer=() parent_der=() parent_issuer=() saved_n=() saved_e=() saved_qx=() saved_qy=()
  ((${#_vp_chain[@]}>0)) || { X509_ERROR='no certificates in the chain'; return 1; }
  __crypto_x509_pem_b64 "$ca_bundle" trust_b64 || return 1
  data.bytes.fromhex "${_vp_chain[0]}" child_der || return 1
  __crypto_x509_cert_parse child_der || return 1
  [[ -z ${4-} ]] || __crypto_x509_tomap "$4" || return 1
  __crypto_x509_cert_check_time_name "$host" || return 1
  if ((__CRYPTO_X509_HAS_EKU && !__CRYPTO_X509_SERVER_AUTH)); then X509_ERROR='certificate is not valid for server authentication'; return 1; fi
  if ((__CRYPTO_X509_HAS_KEY_USAGE && !__CRYPTO_X509_DIGITAL_SIGNATURE)); then X509_ERROR='certificate key usage does not permit digital signatures'; return 1; fi
  child_issuer=("${__CRYPTO_X509_CERT_ISSUER[@]}")
  child_hex=${_vp_chain[0]}
  while ((depth<9)); do
    # Prefer issuers sent by the server; only scan the CA bundle at the chain end.  A certificate
    # already on the path is not taken again: a self-signed root the server sent along is its own
    # issuer, and must end the path at the CA bundle instead of looping.
    local found=0
    for ((i=1;i<${#_vp_chain[@]};i++)); do
      [[ $used != *" $i "* ]] || continue
      data.bytes.fromhex "${_vp_chain[i]}" parent_der || continue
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
      child_hex=${_vp_chain[matched_peer_index]}; used+="$matched_peer_index "
      child_issuer=("${parent_issuer[@]}")
      depth=$((depth+1))
      continue
    fi

    # A trust anchor terminates the path; its own signature is not checked.
    match_index=-1
    data.array.local cand_subject=() needles=()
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
    return 0
  done
  X509_ERROR='certificate chain is too deep'
  return 1
}

# The bodies of the public functions (verify, verify_chain, parse, pem_read: one default file each,
# which checks the arguments and calls these).

__crypto_x509_verify_file() { # HOST CABUNDLE CHAINFILE
  data.array.local _vf_chain
  local _vf_n
  X509_ERROR=
  [[ -r $3 ]] || { X509_ERROR="cannot read $3"; return 1; }
  data.array.clear _vf_chain
  __crypto_x509_pem_hex "$3" _vf_chain || { X509_ERROR=${X509_ERROR:-"no certificates in $3"}; return 1; }
  data.array.length _vf_chain _vf_n || return 2
  (( _vf_n > 0 )) || { X509_ERROR="no certificates in $3"; return 1; }
  __crypto_x509_verify_peer_chain "$1" "$2" _vf_chain
}

__crypto_x509_verify_chain_impl() { # HOST CABUNDLE CHAIN [LEAFMAP]
  local -n _vc_in=$3
  data.array.local _vc_chain
  X509_ERROR=
  data.array.slice _vc_in 0 '' _vc_chain || return 2
  __crypto_x509_verify_peer_chain "$1" "$2" _vc_chain "${4-}"
}

__crypto_x509_parse_impl() { # DER MAP
  local -n _pi_in=$1
  data.array.local _pi_der
  X509_ERROR=
  data.array.slice _pi_in 0 '' _pi_der || return 2
  __crypto_x509_cert_parse _pi_der || { X509_ERROR=${X509_ERROR:-'invalid DER certificate'}; return 1; }
  __crypto_x509_tomap "$2"
}

__crypto_x509_pem_read_impl() { # FILE ARRAY
  local -n _pri_out=$2
  data.array.local _pri_hex
  X509_ERROR=
  [[ -r $1 ]] || { X509_ERROR="cannot read $1"; return 1; }
  data.array.clear _pri_hex
  __crypto_x509_pem_hex "$1" _pri_hex || { X509_ERROR="no valid PEM certificates in $1"; return 1; }
  data.array.slice _pri_hex 0 '' _pri_out || return 2
}

# ---------------------------------------------------------------------------
# bash 3.2 to 4.2 have no namerefs: the functions above that take arrays by name with "local -n"
# are defined again here, copying the arrays with eval (as the former bash 3.2 default did).
# Everything else in this file is shared by every bash.
# ---------------------------------------------------------------------------
# (imported in a command of its own: an alias expands only in code read after it)
if shlibs.bashbefore 4 3; then
shlibs.import crypto.util data.bytes.fromhex data.bytes.tohex data.bytes.tostr \
  data.map.clear data.map.set crypto.hash.sha256.bytes crypto.hash.sha384.bytes \
  crypto.asn1.der_read crypto.asn1.oid_text crypto.sig.ecdsa crypto.sig.rsa_pkcs1 crypto.sig.rsa_pss \
  str.lower time.now time.epochutc net.ip.tohex
__CRYPTO_X509_B64=()   # base64 decoding table (__crypto_x509_b64_init)
fi
if shlibs.bashbefore 4 3; then

__crypto_x509_b64_init() {
  [ ${#__CRYPTO_X509_B64[@]} -gt 0 ] && return 0
  local i c k alphabet='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
  for ((i=0;i<256;i++)); do __CRYPTO_X509_B64[i]=0; done
  for ((i=0;i<64;i++)); do c=${alphabet:i:1}; printf -v k '%d' "'$c"; __CRYPTO_X509_B64[k]=$i; done
}

__crypto_x509_b64val() { # CHAR OUT
  local k
  printf -v k '%d' "'$1"
  eval "$2=\${__CRYPTO_X509_B64[$k]:-0}"
}

# __crypto_x509_sha256 / __crypto_x509_sha384 IN OUT   crypto.hash.* on native arrays
__crypto_x509_sha256() { __crypto_na_out "$1" "$1"; crypto.hash.sha256.bytes "$1" "$2" || return; __crypto_na_sync "$2"; }

__crypto_x509_sha384() { __crypto_na_out "$1" "$1"; crypto.hash.sha384.bytes "$1" "$2" || return; __crypto_na_sync "$2"; }

# Accept the bounded SHA-256 RSASSA-PSS X.509 profile: MGF1/SHA-256,
# 32-byte salt, trailerField 1. Parameters outside this profile fail closed.
__crypto_x509_cert_pss_params_supported() { # ALGORITHM_IDENTIFIER_CONTENTS
  eval "local -a _psp_alg=(\"\${$1[@]}\")"
  local _psp_tag _psp_off _psp_len _psp_next _psp_oid _psp_pos=0 _psp_field_next _psp_inner_oid
  local -a _psp_params=() _psp_hashalg=() _psp_mgf=() _psp_mgfparam=() _psp_integer=()
  crypto.asn1.der_read _psp_alg 0 _psp_tag _psp_off _psp_len _psp_next || return 1
  (( _psp_tag==48 )) || return 1
  _psp_params=("${_psp_alg[@]:_psp_off:_psp_len}")
  crypto.asn1.der_read _psp_params 0 _psp_tag _psp_off _psp_len _psp_next || return 1
  (( _psp_tag==6 )) || return 1
  crypto.asn1.oid_text _psp_params "$_psp_off" "$_psp_len" _psp_oid || return 1
  [[ $_psp_oid == 1.2.840.113549.1.1.10 ]] || return 1
  _psp_pos=$_psp_next
  crypto.asn1.der_read _psp_params "$_psp_pos" _psp_tag _psp_off _psp_len _psp_next || return 1
  (( _psp_tag==48 && _psp_next==${#_psp_params[@]} )) || return 1
  local -a _psp_fields=("${_psp_params[@]:_psp_off:_psp_len}")
  _psp_pos=0
  # hashAlgorithm [0] EXPLICIT AlgorithmIdentifier(SHA-256)
  crypto.asn1.der_read _psp_fields "$_psp_pos" _psp_tag _psp_off _psp_len _psp_next || return 1
  (( _psp_tag==160 )) || return 1
  _psp_field_next=$_psp_next
  _psp_hashalg=("${_psp_fields[@]:_psp_off:_psp_len}")
  crypto.asn1.der_read _psp_hashalg 0 _psp_tag _psp_off _psp_len _psp_next || return 1
  (( _psp_tag==48 )) || return 1
  local -a _psp_hash_id=("${_psp_hashalg[@]:_psp_off:_psp_len}")
  crypto.asn1.der_read _psp_hash_id 0 _psp_tag _psp_off _psp_len _psp_next || return 1
  (( _psp_tag==6 )) || return 1
  crypto.asn1.oid_text _psp_hash_id "$_psp_off" "$_psp_len" _psp_inner_oid || return 1
  [[ $_psp_inner_oid == 2.16.840.1.101.3.4.2.1 ]] || return 1
  _psp_pos=$_psp_next
  if ((_psp_pos<${#_psp_hash_id[@]})); then
    crypto.asn1.der_read _psp_hash_id "$_psp_pos" _psp_tag _psp_off _psp_len _psp_next || return 1
    (( _psp_tag==5 && _psp_len==0 && _psp_next==${#_psp_hash_id[@]} )) || return 1
  fi
  # maskGenAlgorithm [1] EXPLICIT AlgorithmIdentifier(MGF1, SHA-256)
  _psp_pos=$_psp_field_next
  crypto.asn1.der_read _psp_fields "$_psp_pos" _psp_tag _psp_off _psp_len _psp_next || return 1
  (( _psp_tag==161 )) || return 1
  _psp_field_next=$_psp_next
  _psp_mgf=("${_psp_fields[@]:_psp_off:_psp_len}")
  crypto.asn1.der_read _psp_mgf 0 _psp_tag _psp_off _psp_len _psp_next || return 1
  (( _psp_tag==48 )) || return 1
  local -a _psp_mgf_id=("${_psp_mgf[@]:_psp_off:_psp_len}")
  crypto.asn1.der_read _psp_mgf_id 0 _psp_tag _psp_off _psp_len _psp_next || return 1
  (( _psp_tag==6 )) || return 1
  crypto.asn1.oid_text _psp_mgf_id "$_psp_off" "$_psp_len" _psp_inner_oid || return 1
  [[ $_psp_inner_oid == 1.2.840.113549.1.1.8 ]] || return 1
  crypto.asn1.der_read _psp_mgf_id "$_psp_next" _psp_tag _psp_off _psp_len _psp_next || return 1
  (( _psp_tag==48 && _psp_next==${#_psp_mgf_id[@]} )) || return 1
  _psp_mgfparam=("${_psp_mgf_id[@]:_psp_off:_psp_len}")
  crypto.asn1.der_read _psp_mgfparam 0 _psp_tag _psp_off _psp_len _psp_next || return 1
  (( _psp_tag==6 )) || return 1
  crypto.asn1.oid_text _psp_mgfparam "$_psp_off" "$_psp_len" _psp_inner_oid || return 1
  [[ $_psp_inner_oid == 2.16.840.1.101.3.4.2.1 ]] || return 1
  _psp_pos=$_psp_next
  if ((_psp_pos<${#_psp_mgfparam[@]})); then
    crypto.asn1.der_read _psp_mgfparam "$_psp_pos" _psp_tag _psp_off _psp_len _psp_next || return 1
    (( _psp_tag==5 && _psp_len==0 && _psp_next==${#_psp_mgfparam[@]} )) || return 1
  fi
  # saltLength [2] EXPLICIT INTEGER 32; optional trailerField must be 1.
  _psp_pos=$_psp_field_next
  crypto.asn1.der_read _psp_fields "$_psp_pos" _psp_tag _psp_off _psp_len _psp_next || return 1
  (( _psp_tag==162 )) || return 1
  _psp_field_next=$_psp_next
  _psp_integer=("${_psp_fields[@]:_psp_off:_psp_len}")
  crypto.asn1.der_read _psp_integer 0 _psp_tag _psp_off _psp_len _psp_next || return 1
  (( _psp_tag==2 && _psp_len==1 && _psp_integer[_psp_off]==32 )) || return 1
  _psp_pos=$_psp_field_next
  if ((_psp_pos<${#_psp_fields[@]})); then
    crypto.asn1.der_read _psp_fields "$_psp_pos" _psp_tag _psp_off _psp_len _psp_next || return 1
    (( _psp_tag==163 )) || return 1
    _psp_field_next=$_psp_next
    _psp_integer=("${_psp_fields[@]:_psp_off:_psp_len}")
    crypto.asn1.der_read _psp_integer 0 _psp_tag _psp_off _psp_len _psp_next || return 1
    (( _psp_tag==2 && _psp_len==1 && _psp_integer[_psp_off]==1 && _psp_next==${#_psp_integer[@]} )) || return 1
    _psp_pos=$_psp_field_next
  fi
  ((_psp_pos==${#_psp_fields[@]}))
  local __x509_rc=$?
  eval "$1=(\"\${_psp_alg[@]}\")"
  return $__x509_rc
}

# __crypto_x509_ascii_from_bytes ARRAY OUT   the bytes as text; status 1 unless all are printable ASCII
__crypto_x509_ascii_from_bytes() {
  local -a _af_a
  eval "_af_a=(\"\${$1[@]}\")"
  local _af_i
  for ((_af_i = 0; _af_i < ${#_af_a[@]}; _af_i++)); do ((_af_a[_af_i] >= 32 && _af_a[_af_i] <= 126)) || return 1; done
  __crypto_na_out _af_a _af_a
  data.bytes.tostr _af_a "$2"
}

# __crypto_x509_cert_parse DER_ARRAY   parse a DER certificate into the __CRYPTO_X509_* fields
# (internal: crypto.x509.parse copies them into a map).  Unknown critical extensions are rejected;
# the public keys supported are RSA and EC on P-256 and P-384.
__crypto_x509_cert_parse() { # DER_ARRAY
  eval "local -a _cp_der=(\"\${$1[@]}\")"
  local tag off len next p outer_end tbs_start tbs_end serial_start sigalg_start issuer_start issuer_end spkialg_end
  local validity_start validity_end subject_start subject_end spki_start spki_end ext_off ext_len ext_next
  local oid critical ca=0 ext_usage=0 digital_sig=0 key_cert_sign=0 server_auth=0
  local -a cert=() tbs=() alg=() sigalg_der=() tbs_sigalg_der=() valid=() rsa=() spki=() bit=() san=() bc=() extseq=() ext=() val=()
  local -a modbytes=() expbytes=() ecpoint=() curvealg=()
  crypto.asn1.der_read _cp_der 0 tag off len next || { X509_ERROR='invalid DER certificate'; return 1; }
  ((tag==48 && next==${#_cp_der[@]})) || { X509_ERROR='certificate must be one DER sequence'; return 1; }
  cert=("${_cp_der[@]:off:len}")
  crypto.asn1.der_read cert 0 tag tbs_start len tbs_end || return 1
  ((tag==48)) || return 1
  tbs=("${cert[@]:tbs_start:len}")
  p=$tbs_end
  crypto.asn1.der_read cert "$p" tag off len next || return 1
  ((tag==48)) || return 1
  alg=("${cert[@]:off:len}")
  sigalg_der=("${cert[@]:p:$((next-p))}")
  crypto.asn1.der_read cert "$next" tag off len outer_end || return 1
  ((tag==3 && len>1 && cert[off]==0)) || return 1
  __CRYPTO_X509_CERT_SIG=("${cert[@]:$((off+1)):$((len-1))}")
  crypto.asn1.der_read alg 0 tag off len next || return 1
  crypto.asn1.oid_text alg "$off" "$len" __CRYPTO_X509_CERT_SIG_OID || return 1
  __CRYPTO_X509_CERT_SIG_PSS=0
  case $__CRYPTO_X509_CERT_SIG_OID in
    1.2.840.113549.1.1.5|1.2.840.113549.1.1.11|1.2.840.113549.1.1.12|1.2.840.10045.4.3.2|1.2.840.10045.4.3.3) ;;
    1.2.840.113549.1.1.10)
      __crypto_x509_cert_pss_params_supported sigalg_der || { X509_ERROR='unsupported RSASSA-PSS certificate parameters'; return 1; }
      __CRYPTO_X509_CERT_SIG_PSS=1 ;;
    *) X509_ERROR="unsupported certificate signature OID $__CRYPTO_X509_CERT_SIG_OID"; return 1 ;;
  esac
  __CRYPTO_X509_CERT_TBS=("${cert[@]:0:tbs_end}")
  p=0; crypto.asn1.der_read tbs "$p" tag off len next || return 1
  ((tag==160)) && p=$next
  crypto.asn1.der_read tbs "$p" tag off len next || return 1; ((tag==2)) || return 1; __CRYPTO_X509_CERT_SERIAL=("${tbs[@]:off:len}"); p=$next
  sigalg_start=$p
  crypto.asn1.der_read tbs "$p" tag off len next || return 1; ((tag==48)) || return 1
  tbs_sigalg_der=("${tbs[@]:sigalg_start:$((next-sigalg_start))}")
  __crypto_na_eq sigalg_der tbs_sigalg_der || { X509_ERROR='certificate signature algorithms do not match'; return 1; }
  local -a tbsalg=("${tbs[@]:$off:$len}")
  p=$next
  crypto.asn1.der_read tbsalg 0 tag off len next || return 1
  crypto.asn1.oid_text tbsalg "$off" "$len" oid || return 1
  [[ $oid == "$__CRYPTO_X509_CERT_SIG_OID" ]] || return 1
  issuer_start=$p
  crypto.asn1.der_read tbs "$p" tag off len next || return 1; ((tag==48)) || return 1
  issuer_end=$next; p=$next; validity_start=$p
  crypto.asn1.der_read tbs "$p" tag off len next || return 1; ((tag==48)) || return 1
  validity_end=$next; valid=("${tbs[@]:$off:$len}")
  crypto.asn1.der_read valid 0 tag off len next || return 1
  local time_tag=$tag time_text
  local -a timebytes=("${valid[@]:$off:$len}")
  __crypto_x509_ascii_from_bytes timebytes time_text || return 1
  __crypto_x509_time_to_epoch "$time_text" __CRYPTO_X509_NOT_BEFORE || return 1
  crypto.asn1.der_read valid "$next" tag off len next || return 1
  time_tag=$tag; timebytes=("${valid[@]:$off:$len}")
  __crypto_x509_ascii_from_bytes timebytes time_text || return 1
  __crypto_x509_time_to_epoch "$time_text" __CRYPTO_X509_NOT_AFTER || return 1
  p=$validity_end; subject_start=$p
  crypto.asn1.der_read tbs "$p" tag off len next || return 1; ((tag==48)) || return 1
  subject_end=$next; p=$next; spki_start=$p
  crypto.asn1.der_read tbs "$p" tag off len next || return 1; ((tag==48)) || return 1
  spki_end=$next; spki=("${tbs[@]:$off:$len}")
  crypto.asn1.der_read spki 0 tag off len next || return 1; ((tag==48)) || return 1
  spkialg_end=$next
  local -a spkialg=("${spki[@]:$off:$len}")
  crypto.asn1.der_read spkialg 0 tag off len next || return 1
  crypto.asn1.oid_text spkialg "$off" "$len" __CRYPTO_X509_KEY_OID || return 1
  __CRYPTO_X509_KEY_TYPE=
  __CRYPTO_X509_KEY_CURVE=
  if [[ $__CRYPTO_X509_KEY_OID == 1.2.840.113549.1.1.1 ]]; then
    __CRYPTO_X509_KEY_TYPE=rsa
  elif [[ $__CRYPTO_X509_KEY_OID == 1.2.840.10045.2.1 ]]; then
    __CRYPTO_X509_KEY_TYPE=ec
    crypto.asn1.der_read spkialg "$next" tag off len next || return 1
    crypto.asn1.oid_text spkialg "$off" "$len" oid || return 1
    case $oid in
      1.2.840.10045.3.1.7) __CRYPTO_X509_KEY_CURVE=p256 ;;
      1.3.132.0.34) __CRYPTO_X509_KEY_CURVE=p384 ;;
      *) X509_ERROR="unsupported EC curve $oid"; return 1 ;;
    esac
  else
    X509_ERROR="unsupported certificate public-key OID $__CRYPTO_X509_KEY_OID"; return 1
  fi
  crypto.asn1.der_read spki "$spkialg_end" tag off len next || return 1; ((tag==3 && len>1 && spki[off]==0)) || return 1
  bit=("${spki[@]:$((off+1)):$((len-1))}")
  if [[ $__CRYPTO_X509_KEY_TYPE == rsa ]]; then
    crypto.asn1.der_read bit 0 tag off len next || return 1; ((tag==48)) || return 1
    rsa=("${bit[@]:$off:$len}")
    crypto.asn1.der_read rsa 0 tag off len next || return 1; ((tag==2)) || return 1
    modbytes=("${rsa[@]:$off:$len}"); [[ ${modbytes[0]} == 0 ]] && modbytes=("${modbytes[@]:1}")
    crypto.asn1.der_read rsa "$next" tag off len next || return 1; ((tag==2)) || return 1
    expbytes=("${rsa[@]:$off:$len}"); [[ ${expbytes[0]} == 0 ]] && expbytes=("${expbytes[@]:1}")
    __CRYPTO_X509_RSA_N=("${modbytes[@]}"); __CRYPTO_X509_RSA_E=("${expbytes[@]}")
    __CRYPTO_X509_EC_QX=(); __CRYPTO_X509_EC_QY=()
  else
    local ec_width
    case $__CRYPTO_X509_KEY_CURVE in p256) ec_width=32 ;; p384) ec_width=48 ;; *) return 1 ;; esac
    ((${#bit[@]}==1+ec_width*2 && bit[0]==4)) || { X509_ERROR='invalid or unsupported EC public point'; return 1; }
    __CRYPTO_X509_EC_QX=("${bit[@]:1:ec_width}"); __CRYPTO_X509_EC_QY=("${bit[@]:1+ec_width:ec_width}")
    __CRYPTO_X509_RSA_N=(); __CRYPTO_X509_RSA_E=()
  fi
  __CRYPTO_X509_CERT_ISSUER=("${tbs[@]:issuer_start:issuer_end-issuer_start}")
  __CRYPTO_X509_CERT_SUBJECT=("${tbs[@]:subject_start:subject_end-subject_start}")
  __CRYPTO_X509_CERT_DER=("${_cp_der[@]}")
  __CRYPTO_X509_CERT_CA=0; __CRYPTO_X509_DNS_NAMES=(); __CRYPTO_X509_IP_NAMES=(); __CRYPTO_X509_SAN_PRESENT=0
  __CRYPTO_X509_HAS_KEY_USAGE=0; __CRYPTO_X509_DIGITAL_SIGNATURE=0; __CRYPTO_X509_KEY_CERT_SIGN=0; __CRYPTO_X509_HAS_EKU=0; __CRYPTO_X509_SERVER_AUTH=0
  # Extensions are optional and follow SubjectPublicKeyInfo.
  p=$spki_end
  if ((p<${#tbs[@]})); then
    crypto.asn1.der_read tbs "$p" tag off len next || return 1
    ((tag==163)) || { X509_ERROR='unsupported optional TBSCertificate field'; return 1; }
    extseq=("${tbs[@]:$off:$len}")
    crypto.asn1.der_read extseq 0 tag off len next || return 1; ((tag==48)) || return 1
    ext=("${extseq[@]:$off:$len}"); p=0
    while ((p<${#ext[@]})); do
      crypto.asn1.der_read ext "$p" tag off len next || return 1; ((tag==48)) || return 1
      local -a oneext=("${ext[@]:$off:$len}"); p=$next
      crypto.asn1.der_read oneext 0 tag off len next || return 1; ((tag==6)) || return 1
      crypto.asn1.oid_text oneext "$off" "$len" oid || return 1
      local q=$next is_critical=0
      crypto.asn1.der_read oneext "$q" tag off len next || return 1
      if ((tag==1)); then ((oneext[off]!=0)) && is_critical=1; q=$next; crypto.asn1.der_read oneext "$q" tag off len next || return 1; fi
      ((tag==4)) || return 1
      val=("${oneext[@]:$off:$len}")
      case $oid in
        2.5.29.19)
          crypto.asn1.der_read val 0 tag off len next || return 1; ((tag==48)) || return 1
          bc=("${val[@]:$off:$len}")
          if ((${#bc[@]})); then
            crypto.asn1.der_read bc 0 tag off len next || return 1
            if ((tag==1)); then ((bc[off]!=0)) && __CRYPTO_X509_CERT_CA=1; fi
          fi ;;
        2.5.29.17)
          __CRYPTO_X509_SAN_PRESENT=1
          crypto.asn1.der_read val 0 tag off len next || return 1; ((tag==48)) || return 1
          san=("${val[@]:$off:$len}"); q=0
          while ((q<${#san[@]})); do
            crypto.asn1.der_read san "$q" tag off len next || return 1
            local -a namebytes=("${san[@]:$off:$len}")
            local name iphex
            if ((tag==130)); then __crypto_x509_ascii_from_bytes namebytes name && [[ -n $name && $name != *' '* ]] || { X509_ERROR='invalid DNS name in certificate subjectAltName'; return 1; }; __CRYPTO_X509_DNS_NAMES+=("$name")
            elif ((tag==135 && (len==4 || len==16))); then local iphex; __crypto_na_tohex namebytes iphex; __CRYPTO_X509_IP_NAMES+=("$iphex")
            fi
            q=$next
          done ;;
        2.5.29.15)
          __CRYPTO_X509_HAS_KEY_USAGE=1
          crypto.asn1.der_read val 0 tag off len next || return 1
          ((tag==3 && len>=2 && val[off]<=7)) || return 1
          (( val[off+1] & 128 )) && __CRYPTO_X509_DIGITAL_SIGNATURE=1
          (( len>=2 && (val[off+1] & 4) )) && __CRYPTO_X509_KEY_CERT_SIGN=1 ;;
        2.5.29.37)
          __CRYPTO_X509_HAS_EKU=1
          crypto.asn1.der_read val 0 tag off len next || return 1; ((tag==48)) || return 1
          local -a eku_seq=("${val[@]:$off:$len}") eku_oid=()
          q=0
          while ((q<${#eku_seq[@]})); do
            crypto.asn1.der_read eku_seq "$q" tag off len next || return 1; ((tag==6)) || return 1
            crypto.asn1.oid_text eku_seq "$off" "$len" oid || return 1
            [[ $oid == 1.3.6.1.5.5.7.3.1 ]] && __CRYPTO_X509_SERVER_AUTH=1
            q=$next
          done ;;
        *) ((is_critical==0)) || { X509_ERROR="unsupported critical certificate extension $oid"; return 1; } ;;
      esac
    done
  fi
  X509_ERROR=
  local __x509_rc=$?
  eval "$1=(\"\${_cp_der[@]}\")"
  return $__x509_rc
}

# __crypto_x509_tomap MAP   the fields __crypto_x509_cert_parse read last into the data.map MAP (emptied
# first): what crypto.x509.parse documents
__crypto_x509_tomap() {
  local _tm_m=$1 _tm_h IFS=' '
  data.map.clear "$_tm_m" || return 1
  __crypto_na_tohex __CRYPTO_X509_CERT_SUBJECT _tm_h; data.map.set "$_tm_m" subject "$_tm_h"
  __crypto_na_tohex __CRYPTO_X509_CERT_ISSUER _tm_h; data.map.set "$_tm_m" issuer "$_tm_h"
  __crypto_na_tohex __CRYPTO_X509_CERT_SERIAL _tm_h; data.map.set "$_tm_m" serial "$_tm_h"
  __crypto_na_tohex __CRYPTO_X509_CERT_TBS _tm_h; data.map.set "$_tm_m" tbs "$_tm_h"
  __crypto_na_tohex __CRYPTO_X509_CERT_SIG _tm_h; data.map.set "$_tm_m" sig "$_tm_h"
  data.map.set "$_tm_m" sig_alg "$__CRYPTO_X509_CERT_SIG_OID"
  data.map.set "$_tm_m" key_alg "$__CRYPTO_X509_KEY_OID"
  data.map.set "$_tm_m" key_type "$__CRYPTO_X509_KEY_TYPE"
  data.map.set "$_tm_m" key_curve "$__CRYPTO_X509_KEY_CURVE"
  _tm_h=; ((${#__CRYPTO_X509_RSA_N[@]} == 0)) || __crypto_na_tohex __CRYPTO_X509_RSA_N _tm_h; data.map.set "$_tm_m" rsa_n "$_tm_h"
  _tm_h=; ((${#__CRYPTO_X509_RSA_E[@]} == 0)) || __crypto_na_tohex __CRYPTO_X509_RSA_E _tm_h; data.map.set "$_tm_m" rsa_e "$_tm_h"
  _tm_h=; ((${#__CRYPTO_X509_EC_QX[@]} == 0)) || __crypto_na_tohex __CRYPTO_X509_EC_QX _tm_h; data.map.set "$_tm_m" ec_x "$_tm_h"
  _tm_h=; ((${#__CRYPTO_X509_EC_QY[@]} == 0)) || __crypto_na_tohex __CRYPTO_X509_EC_QY _tm_h; data.map.set "$_tm_m" ec_y "$_tm_h"
  data.map.set "$_tm_m" not_before "$__CRYPTO_X509_NOT_BEFORE"
  data.map.set "$_tm_m" not_after "$__CRYPTO_X509_NOT_AFTER"
  data.map.set "$_tm_m" dns "${__CRYPTO_X509_DNS_NAMES[*]}"
  data.map.set "$_tm_m" ip "${__CRYPTO_X509_IP_NAMES[*]}"
  data.map.set "$_tm_m" san "$__CRYPTO_X509_SAN_PRESENT"
  data.map.set "$_tm_m" ca "$__CRYPTO_X509_CERT_CA"
  data.map.set "$_tm_m" key_usage "$__CRYPTO_X509_HAS_KEY_USAGE"
  data.map.set "$_tm_m" digital_signature "$__CRYPTO_X509_DIGITAL_SIGNATURE"
  data.map.set "$_tm_m" key_cert_sign "$__CRYPTO_X509_KEY_CERT_SIGN"
  data.map.set "$_tm_m" eku "$__CRYPTO_X509_HAS_EKU"
  data.map.set "$_tm_m" server_auth "$__CRYPTO_X509_SERVER_AUTH"
}

# PEM certificate bundles, using only Bash.
# __crypto_x509_pem_b64 FILE OUT_B64_ARRAY   one element per certificate: its base64 text, checked for
# alphabet and length but not decoded (a CA bundle has over a hundred certificates and a chain
# needs one of them: see __crypto_x509_verify_peer_chain).
__crypto_x509_pem_b64() { # FILE OUT_B64_ARRAY
  local file=$1 line in_pem=0 encoded=
  eval "local -a _pr_out=(\"\${$2[@]}\")"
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
  local __x509_rc=$?
  eval "$2=(\"\${_pr_out[@]}\")"
  return $__x509_rc
}

# __crypto_x509_b64_hex BASE64 OUTVAR   decode to hex: eight characters (six bytes) per step, and the
# last four, which may be padded, on their own
__crypto_x509_b64_hex() {
  local _bx_e=$1 _bx_c _bx_h _bx_hex= _bx_ch
  local -i _bx_i _bx_n=$(( ${#1} - 4 )) _bx_a _bx_b _bx_c2 _bx_d _bx_e4 _bx_e5 _bx_e6 _bx_e7
  ((_bx_n >= 0 && _bx_n % 4 == 0)) || return 1
  for ((_bx_i = 0; _bx_i + 8 <= _bx_n; _bx_i += 8)); do
    _bx_c=${_bx_e:_bx_i:8}
    __crypto_x509_b64_init
    __crypto_x509_b64val "${_bx_c:0:1}" _bx_a
    __crypto_x509_b64val "${_bx_c:1:1}" _bx_b
    __crypto_x509_b64val "${_bx_c:2:1}" _bx_c2
    __crypto_x509_b64val "${_bx_c:3:1}" _bx_d
    __crypto_x509_b64val "${_bx_c:4:1}" _bx_e4
    __crypto_x509_b64val "${_bx_c:5:1}" _bx_e5
    __crypto_x509_b64val "${_bx_c:6:1}" _bx_e6
    __crypto_x509_b64val "${_bx_c:7:1}" _bx_e7
    printf -v _bx_h '%012x' "$(( _bx_a<<42 | _bx_b<<36 | _bx_c2<<30 | _bx_d<<24 | _bx_e4<<18 | _bx_e5<<12 | _bx_e6<<6 | _bx_e7 ))"
    _bx_hex+=$_bx_h
  done
  for ((; _bx_i < ${#_bx_e}; _bx_i += 4)); do
    _bx_c=${_bx_e:_bx_i:4}
    __crypto_x509_b64_init
    __crypto_x509_b64val "${_bx_c:0:1}" _bx_a
    __crypto_x509_b64val "${_bx_c:1:1}" _bx_b
    _bx_ch=${_bx_c:2:1}; _bx_c2=0; [[ $_bx_ch == = ]] || __crypto_x509_b64val "$_bx_ch" _bx_c2
    _bx_ch=${_bx_c:3:1}; _bx_d=0; [[ $_bx_ch == = ]] || __crypto_x509_b64val "$_bx_ch" _bx_d
    printf -v _bx_h '%02x' "$(( _bx_a << 2 | _bx_b >> 4 ))"; _bx_hex+=$_bx_h
    [[ ${_bx_c:2:1} == = ]] || { printf -v _bx_h '%02x' "$(( (_bx_b & 15) << 4 | _bx_c2 >> 2 ))"; _bx_hex+=$_bx_h; }
    [[ ${_bx_c:3:1} == = ]] || { printf -v _bx_h '%02x' "$(( (_bx_c2 & 3) << 6 | _bx_d ))"; _bx_hex+=$_bx_h; }
  done
  printf -v "$2" %s "$_bx_hex"
}

# __crypto_x509_pem_hex FILE OUT_HEX_ARRAY   every certificate of FILE, decoded: DER as hex
__crypto_x509_pem_hex() { # FILE OUT_HEX_ARRAY
  eval "local -a _pem_out=(\"\${$2[@]}\")"
  local -a _pem_b64=()
  local _pem_e _pem_hex
  _pem_out=()
  __crypto_x509_pem_b64 "$1" _pem_b64 || return 1
  for _pem_e in "${_pem_b64[@]}"; do
    __crypto_x509_b64_hex "$_pem_e" _pem_hex || return 1
    _pem_out+=("$_pem_hex")
  done
  local __x509_rc=$?
  eval "$2=(\"\${_pem_out[@]}\")"
  return $__x509_rc
}

# __crypto_x509_b64_needles BYTES OUT_ARRAY   three base64 strings, one of which occurs in the base64
# text of any data that contains BYTES: BYTES can start at a position that is 0, 1 or 2 past a
# multiple of three, and for each case the whole 3-byte groups inside it encode to fixed text.
__crypto_x509_b64_needles() {
  eval "local -a _bn_in=(\"\${$1[@]}\")"
  eval "local -a _bn_out=(\"\${$2[@]}\")"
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
  local __x509_rc=$?
  eval "$1=(\"\${_bn_in[@]}\")"
  eval "$2=(\"\${_bn_out[@]}\")"
  return $__x509_rc
}

__crypto_x509_dns_match() { # HOST PATTERN
  local host pattern
  str.lower "$1" host
  str.lower "$2" pattern
  if [[ $pattern == \*.* ]]; then
    local suffix=${pattern#*.} first=${host%%.*}
    [[ $host == *.* && -n $first && $first != *.* && ${host#*.} == "$suffix" ]]
  else
    [[ $host == "$pattern" ]]
  fi
}

# __crypto_x509_cert_signature_check CHILD_DER ISSUER_KEY_TYPE ISSUER_KEY_1 ISSUER_KEY_2   parse the
# child certificate and check its signature with the issuer's key: rsa N E, or ec X Y (byte arrays)
__crypto_x509_cert_signature_check() {
  local -a _csc_der _csc_k1 _csc_k2 _csc_digest=()
  eval "_csc_der=(\"\${$1[@]}\") _csc_k1=(\"\${$3[@]}\") _csc_k2=(\"\${$4[@]}\")"
  local _csc_type=$2 _csc_started=$SECONDS _csc_rc=0
  __crypto_x509_cert_parse _csc_der || return 1
  # SHA-384 for ecdsa-with-SHA384 and sha384WithRSAEncryption, else SHA-256
  if [[ $__CRYPTO_X509_CERT_SIG_OID == 1.2.840.10045.4.3.3 || $__CRYPTO_X509_CERT_SIG_OID == 1.2.840.113549.1.1.12 ]]; then
    __crypto_x509_sha384 __CRYPTO_X509_CERT_TBS _csc_digest
  else
    __crypto_x509_sha256 __CRYPTO_X509_CERT_TBS _csc_digest
  fi
  if [[ ( $__CRYPTO_X509_CERT_SIG_OID == 1.2.840.113549.1.1.11 || $__CRYPTO_X509_CERT_SIG_OID == 1.2.840.113549.1.1.12 ) && $_csc_type == rsa ]]; then
    crypto.sig.rsa_pkcs1 _csc_k1 _csc_k2 __CRYPTO_X509_CERT_SIG _csc_digest || _csc_rc=1
  elif [[ $__CRYPTO_X509_CERT_SIG_OID == 1.2.840.113549.1.1.10 && $__CRYPTO_X509_CERT_SIG_PSS == 1 && $_csc_type == rsa ]]; then
    crypto.sig.rsa_pss _csc_k1 _csc_k2 __CRYPTO_X509_CERT_SIG _csc_digest || _csc_rc=1
  elif [[ ( $__CRYPTO_X509_CERT_SIG_OID == 1.2.840.10045.4.3.2 || $__CRYPTO_X509_CERT_SIG_OID == 1.2.840.10045.4.3.3 ) && $_csc_type == ec ]]; then
    crypto.sig.ecdsa _csc_k1 _csc_k2 __CRYPTO_X509_CERT_SIG _csc_digest || _csc_rc=1
  else
    X509_ERROR='certificate signature algorithm does not match issuer key type'; return 1
  fi
  [[ ${TLS_DEBUG:-0} != 1 ]] || printf 'certificate signature %s (%s) checked in %ds\n' "$__CRYPTO_X509_CERT_SIG_OID" "$_csc_type" "$((SECONDS-_csc_started))" >&2
  (( _csc_rc == 0 ))
}

# Fast extraction of Subject DER bytes (tag + length + value) without full certificate parsing.
__crypto_x509_cert_subject() { # DER_ARRAY OUT_SUBJECT_ARRAY
  eval "local -a _cs_der=(\"\${$1[@]}\")"
  eval "local -a _cs_sub=(\"\${$2[@]}\")"
  local tag off len next p tbs_start
  crypto.asn1.der_read _cs_der 0 tag off len next || return 1
  ((tag==48)) || return 1
  local -a cert=("${_cs_der[@]:off:len}")
  crypto.asn1.der_read cert 0 tag tbs_start len next || return 1
  ((tag==48)) || return 1
  local -a tbs=("${cert[@]:tbs_start:len}")
  p=0
  crypto.asn1.der_read tbs "$p" tag off len next || return 1
  ((tag==160)) && p=$next
  crypto.asn1.der_read tbs "$p" tag off len next || return 1; p=$next # serial
  crypto.asn1.der_read tbs "$p" tag off len next || return 1; p=$next # sigalg
  crypto.asn1.der_read tbs "$p" tag off len next || return 1; p=$next # issuer
  crypto.asn1.der_read tbs "$p" tag off len next || return 1; p=$next # validity
  crypto.asn1.der_read tbs "$p" tag off len next || return 1          # subject
  _cs_sub=("${tbs[@]:p:next-p}")
  local __x509_rc=$?
  eval "$1=(\"\${_cs_der[@]}\")"
  eval "$2=(\"\${_cs_sub[@]}\")"
  return $__x509_rc
}

# Verify a peer chain to a PEM trust bundle, plus the leaf identity.
# __crypto_x509_verify_peer_chain HOST CA_BUNDLE CHAIN [LEAFMAP]   CHAIN: native array of DER as hex, the
# leaf first.  The leaf's fields go to the data.map LEAFMAP, when given, once it is parsed.
__crypto_x509_verify_peer_chain() { # HOST CA_BUNDLE CHAIN [LEAFMAP]
  eval "local -a _vp_chain=(\"\${$3[@]}\")"
  local host=$1 ca_bundle=$2 depth=0 i match_index matched_peer_index=0 child_hex used=' 0 '
  local issuer_type=
  local -a trust_b64=() child_der=() child_issuer=() parent_der=() parent_issuer=() saved_n=() saved_e=() saved_qx=() saved_qy=()
  ((${#_vp_chain[@]}>0)) || { X509_ERROR='no certificates in the chain'; return 1; }
  __crypto_x509_pem_b64 "$ca_bundle" trust_b64 || return 1
  __crypto_na_fromhex "${_vp_chain[0]}" child_der || return 1
  __crypto_x509_cert_parse child_der || return 1
  [[ -z ${4-} ]] || __crypto_x509_tomap "$4" || return 1
  __crypto_x509_cert_check_time_name "$host" || return 1
  if ((__CRYPTO_X509_HAS_EKU && !__CRYPTO_X509_SERVER_AUTH)); then X509_ERROR='certificate is not valid for server authentication'; return 1; fi
  if ((__CRYPTO_X509_HAS_KEY_USAGE && !__CRYPTO_X509_DIGITAL_SIGNATURE)); then X509_ERROR='certificate key usage does not permit digital signatures'; return 1; fi
  child_issuer=("${__CRYPTO_X509_CERT_ISSUER[@]}")
  child_hex=${_vp_chain[0]}
  while ((depth<9)); do
    # Prefer issuers sent by the server; only scan the CA bundle at the chain end.  A certificate
    # already on the path is not taken again: a self-signed root the server sent along is its own
    # issuer, and must end the path at the CA bundle instead of looping.
    local found=0
    for ((i=1;i<${#_vp_chain[@]};i++)); do
      [[ $used != *" $i "* ]] || continue
      __crypto_na_fromhex "${_vp_chain[i]}" parent_der || continue
      __crypto_x509_cert_parse parent_der || continue
      if [[ ${child_issuer[*]} == "${__CRYPTO_X509_CERT_SUBJECT[*]}" && $__CRYPTO_X509_CERT_CA == 1 && ( $__CRYPTO_X509_HAS_KEY_USAGE == 0 || $__CRYPTO_X509_KEY_CERT_SIGN == 1 ) ]]; then
        issuer_type=$__CRYPTO_X509_KEY_TYPE; saved_n=("${__CRYPTO_X509_RSA_N[@]}"); saved_e=("${__CRYPTO_X509_RSA_E[@]}")
        saved_qx=("${__CRYPTO_X509_EC_QX[@]}"); saved_qy=("${__CRYPTO_X509_EC_QY[@]}")
        parent_issuer=("${__CRYPTO_X509_CERT_ISSUER[@]}"); matched_peer_index=$i; found=1; break
      fi
    done
    if ((found)); then
      __crypto_na_fromhex "$child_hex" child_der || return 1
      if [[ $issuer_type == rsa ]]; then __crypto_x509_cert_signature_check child_der rsa saved_n saved_e
      else __crypto_x509_cert_signature_check child_der ec saved_qx saved_qy; fi || { X509_ERROR='certificate chain signature verification failed'; return 1; }
      child_hex=${_vp_chain[matched_peer_index]}; used+="$matched_peer_index "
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
      __crypto_na_fromhex "$cand_hex" parent_der || continue
      __crypto_x509_cert_subject parent_der cand_subject || continue
      if [[ ${child_issuer[*]} == "${cand_subject[*]}" ]]; then
        __crypto_x509_cert_parse parent_der || continue
        match_index=$i; break
      fi
    done
    ((match_index>=0)) || { X509_ERROR='certificate chain does not reach a supplied CA'; return 1; }
    issuer_type=$__CRYPTO_X509_KEY_TYPE; saved_n=("${__CRYPTO_X509_RSA_N[@]}"); saved_e=("${__CRYPTO_X509_RSA_E[@]}")
    saved_qx=("${__CRYPTO_X509_EC_QX[@]}"); saved_qy=("${__CRYPTO_X509_EC_QY[@]}")
    __crypto_na_fromhex "$child_hex" child_der || return 1
    if [[ $issuer_type == rsa ]]; then __crypto_x509_cert_signature_check child_der rsa saved_n saved_e
    else __crypto_x509_cert_signature_check child_der ec saved_qx saved_qy; fi || { X509_ERROR='certificate chain signature verification failed'; return 1; }
    return 0
  done
  X509_ERROR='certificate chain is too deep'
  return 1
}

__crypto_x509_verify_file() { # HOST CABUNDLE CHAINFILE
  local -a _vf_chain=()
  X509_ERROR=
  [[ -r $3 ]] || { X509_ERROR="cannot read $3"; return 1; }
  __crypto_x509_pem_hex "$3" _vf_chain || { X509_ERROR=${X509_ERROR:-"no certificates in $3"}; return 1; }
  (( ${#_vf_chain[@]} > 0 )) || { X509_ERROR="no certificates in $3"; return 1; }
  __crypto_x509_verify_peer_chain "$1" "$2" _vf_chain
}

__crypto_x509_verify_chain_impl() { # HOST CABUNDLE CHAIN [LEAFMAP]
  local -a _vc_chain
  __crypto_na_in "$3" _vc_chain
  X509_ERROR=
  __crypto_x509_verify_peer_chain "$1" "$2" _vc_chain "${4-}"
}

__crypto_x509_parse_impl() { # DER MAP
  local -a _pi_der
  __crypto_na_in "$1" _pi_der
  X509_ERROR=
  __crypto_x509_cert_parse _pi_der || { X509_ERROR=${X509_ERROR:-'invalid DER certificate'}; return 1; }
  __crypto_x509_tomap "$2"
}

__crypto_x509_pem_read_impl() { # FILE ARRAY
  local -a _pri_hex=()
  X509_ERROR=
  [[ -r $1 ]] || { X509_ERROR="cannot read $1"; return 1; }
  __crypto_x509_pem_hex "$1" _pri_hex || { X509_ERROR="no valid PEM certificates in $1"; return 1; }
  __crypto_na_out _pri_hex "$2"
}
fi
