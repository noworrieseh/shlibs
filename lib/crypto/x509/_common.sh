shlibs.import data.array.local data.array.isarray data.array.global

# module state: data.array arrays made once, when the module is loaded (only data.array.global and
# data.array.local make arrays)
for __shlibs_arr in __CRYPTO_X509_CERT_SERIAL __CRYPTO_X509_RSA_E __CRYPTO_X509_EC_QY; do
    data.array.isarray "$__shlibs_arr" || data.array.global "$__shlibs_arr"
done
unset __shlibs_arr
# crypto.x509 internals: the certificate checks behind crypto.x509.* (the public functions are one
# default file each; see DESIGN.md).  Portable sh port of _common.bash: POSIX syntax throughout and
# data.array.* proxy arrays (NAME__a_n, NAME__a_0 ...) instead of native arrays.  The DER walk reads
# the proxies through crypto.asn1 and writes its own results as proxies; data.bytes, crypto.hash and
# crypto.sig take the same proxies at the boundaries.  Errors in X509_ERROR.
shlibs.import crypto.util data.bytes.tostr data.map.clear data.map.set \
  data.array.fill data.array.push data.array.slice data.array.join data.array.local \
  crypto.hash.sha256.bytes crypto.hash.sha384.bytes crypto.asn1.der_read crypto.asn1.oid_text \
  str.lower time.now time.epochutc net.ip.tohex

X509_ERROR=

# ---------------------------------------------------------------------------
# Small POSIX helpers.  Byte arrays are data.array.* proxies; lists of names (SAN names, hex DER,
# base64 text) are ordinary space-separated strings, which POSIX shell can split with `set --`.

# __x509_take N TEXT OUTVAR   the first N bytes of TEXT
__x509_take() {
  local __xt_n=$1 __xt_s=$2 __xt_p= __xt_r
  while [ "$__xt_n" -gt 0 ]; do __xt_p=$__xt_p?; __xt_n=$((__xt_n - 1)); done
  __xt_r=${__xt_s#$__xt_p}
  eval "$3=\${__xt_s%\"\$__xt_r\"}"
}

# __x509_dec TEXT OUTVAR   TEXT as a decimal number (no leading-zero/octal traps)
__x509_dec() {
  local __xd_v=$1
  while :; do
    case $__xd_v in 0*) __xd_v=${__xd_v#0} ;; *) break ;; esac
  done
  eval "$2=\$(( ${__xd_v:-0} ))"
}

# __x509_len NAME OUTVAR / __x509_at NAME INDEX OUTVAR   the proxy array's size and one element
__x509_len() { eval "$2=\${${1}__a_n:-0}"; }
__x509_at() { eval "$3=\${${1}__a_$2:-}"; }

# __x509_b64val CHAR OUTVAR   the base64 value of CHAR; 1 for anything else
__x509_b64val() {
  local __xbv
  case $1 in
    A) __xbv=0 ;;
    B) __xbv=1 ;;
    C) __xbv=2 ;;
    D) __xbv=3 ;;
    E) __xbv=4 ;;
    F) __xbv=5 ;;
    G) __xbv=6 ;;
    H) __xbv=7 ;;
    I) __xbv=8 ;;
    J) __xbv=9 ;;
    K) __xbv=10 ;;
    L) __xbv=11 ;;
    M) __xbv=12 ;;
    N) __xbv=13 ;;
    O) __xbv=14 ;;
    P) __xbv=15 ;;
    Q) __xbv=16 ;;
    R) __xbv=17 ;;
    S) __xbv=18 ;;
    T) __xbv=19 ;;
    U) __xbv=20 ;;
    V) __xbv=21 ;;
    W) __xbv=22 ;;
    X) __xbv=23 ;;
    Y) __xbv=24 ;;
    Z) __xbv=25 ;;
    a) __xbv=26 ;;
    b) __xbv=27 ;;
    c) __xbv=28 ;;
    d) __xbv=29 ;;
    e) __xbv=30 ;;
    f) __xbv=31 ;;
    g) __xbv=32 ;;
    h) __xbv=33 ;;
    i) __xbv=34 ;;
    j) __xbv=35 ;;
    k) __xbv=36 ;;
    l) __xbv=37 ;;
    m) __xbv=38 ;;
    n) __xbv=39 ;;
    o) __xbv=40 ;;
    p) __xbv=41 ;;
    q) __xbv=42 ;;
    r) __xbv=43 ;;
    s) __xbv=44 ;;
    t) __xbv=45 ;;
    u) __xbv=46 ;;
    v) __xbv=47 ;;
    w) __xbv=48 ;;
    x) __xbv=49 ;;
    y) __xbv=50 ;;
    z) __xbv=51 ;;
    0) __xbv=52 ;;
    1) __xbv=53 ;;
    2) __xbv=54 ;;
    3) __xbv=55 ;;
    4) __xbv=56 ;;
    5) __xbv=57 ;;
    6) __xbv=58 ;;
    7) __xbv=59 ;;
    8) __xbv=60 ;;
    9) __xbv=61 ;;
    +) __xbv=62 ;;
    /) __xbv=63 ;;
    *) return 1 ;;
  esac
  eval "$2=\$__xbv"
}

# __x509_b64char N OUTVAR   the reverse map, used to make the search needles
__x509_b64char() {
  local __xbc_s='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/' __xbc_i=$1
  while [ "$__xbc_i" -gt 0 ]; do __xbc_s=${__xbc_s#?}; __xbc_i=$((__xbc_i - 1)); done
  eval "$2=\${__xbc_s%\"\${__xbc_s#?}\"}"
}

# Kept for callers of the portable default: no table is needed here.
__crypto_x509_b64_init() { return 0; }
__crypto_x509_b64val() { __x509_b64val "$1" "$2"; }

# __x509_hex_i / __x509_hex_N   two lowercase hex digits of byte N, generated once at load
__x509_hex_make() {
  local __xhm_v=$1 __xhm_h __xhm_d
  __xhm_h=
  for __xhm_d in $((__xhm_v / 16)) $((__xhm_v % 16)); do
    case $__xhm_d in
      10) __xhm_d=a ;; 11) __xhm_d=b ;; 12) __xhm_d=c ;;
      13) __xhm_d=d ;; 14) __xhm_d=e ;; 15) __xhm_d=f ;;
    esac
    __xhm_h=$__xhm_h$__xhm_d
  done
  eval "__x509_hex_$__xhm_v=\$__xhm_h"
}
__x509_hex_i=0
while [ "$__x509_hex_i" -lt 256 ]; do
  __x509_hex_make "$__x509_hex_i"
  __x509_hex_i=$((__x509_hex_i + 1))
done
unset __x509_hex_i

# __x509_ipv4 TEXT   status 0 for four decimal octets separated by dots
__x509_ipv4() {
  local __xi_ifs=$IFS __xi_glob=0 __xi_p
  case $- in *f*) ;; *) __xi_glob=1; set -f ;; esac
  IFS=.
  set -- $1
  IFS=$__xi_ifs
  [ "$__xi_glob" -eq 1 ] && set +f
  [ $# -eq 4 ] || return 1
  for __xi_p in "$@"; do
    case $__xi_p in ''|*[!0123456789]*) return 1 ;; esac
  done
  return 0
}

__crypto_x509_sha256() { __crypto_na_out "$1" "$1"; crypto.hash.sha256.bytes "$1" "$2" || return; __crypto_na_sync "$2"; }
__crypto_x509_sha384() { __crypto_na_out "$1" "$1"; crypto.hash.sha384.bytes "$1" "$2" || return; __crypto_na_sync "$2"; }

# Accept the bounded SHA-256 RSASSA-PSS X.509 profile: MGF1/SHA-256,
# 32-byte salt, trailerField 1. Parameters outside this profile fail closed.
__crypto_x509_cert_pss_params_supported() { # ALGORITHM_IDENTIFIER_CONTENTS (proxy)
  data.array.local __x509_psp_fields __x509_psp_hash_id __x509_psp_mgf_id __x509_psp_mgfparam __x509_psp_integer
  local _psp_tag _psp_off _psp_len _psp_next _psp_oid _psp_pos=0 _psp_field_next _psp_inner_oid
  data.array.local __x509_psp_alg __x509_psp_params __x509_psp_hashalg __x509_psp_mgf \
    __x509_psp_mgfparam __x509_psp_integer __x509_psp_fields __x509_psp_hash_id \
    __x509_psp_mgf_id __x509_psp_n
  __crypto_na_copy "$1" __x509_psp_alg || return 1
  crypto.asn1.der_read __x509_psp_alg 0 _psp_tag _psp_off _psp_len _psp_next || return 1
  [ "$_psp_tag" -eq 48 ] || return 1
  data.array.slice __x509_psp_alg "$_psp_off" "$_psp_len" __x509_psp_params
  crypto.asn1.der_read __x509_psp_params 0 _psp_tag _psp_off _psp_len _psp_next || return 1
  [ "$_psp_tag" -eq 6 ] || return 1
  crypto.asn1.oid_text __x509_psp_params "$_psp_off" "$_psp_len" _psp_oid || return 1
  [ "$_psp_oid" = 1.2.840.113549.1.1.10 ] || return 1
  _psp_pos=$_psp_next
  crypto.asn1.der_read __x509_psp_params "$_psp_pos" _psp_tag _psp_off _psp_len _psp_next || return 1
  [ "$_psp_tag" -eq 48 ] || return 1
  __x509_len __x509_psp_params _psp_n
  [ "$_psp_next" -eq "$_psp_n" ] || return 1
  data.array.slice __x509_psp_params "$_psp_off" "$_psp_len" __x509_psp_fields
  _psp_pos=0
  # hashAlgorithm [0] EXPLICIT AlgorithmIdentifier(SHA-256)
  crypto.asn1.der_read __x509_psp_fields "$_psp_pos" _psp_tag _psp_off _psp_len _psp_next || return 1
  [ "$_psp_tag" -eq 160 ] || return 1
  _psp_field_next=$_psp_next
  data.array.slice __x509_psp_fields "$_psp_off" "$_psp_len" __x509_psp_hashalg
  crypto.asn1.der_read __x509_psp_hashalg 0 _psp_tag _psp_off _psp_len _psp_next || return 1
  [ "$_psp_tag" -eq 48 ] || return 1
  data.array.slice __x509_psp_hashalg "$_psp_off" "$_psp_len" __x509_psp_hash_id
  crypto.asn1.der_read __x509_psp_hash_id 0 _psp_tag _psp_off _psp_len _psp_next || return 1
  [ "$_psp_tag" -eq 6 ] || return 1
  crypto.asn1.oid_text __x509_psp_hash_id "$_psp_off" "$_psp_len" _psp_inner_oid || return 1
  [ "$_psp_inner_oid" = 2.16.840.1.101.3.4.2.1 ] || return 1
  _psp_pos=$_psp_next
  __x509_len __x509_psp_hash_id _psp_n
  if [ "$_psp_pos" -lt "$_psp_n" ]; then
    crypto.asn1.der_read __x509_psp_hash_id "$_psp_pos" _psp_tag _psp_off _psp_len _psp_next || return 1
    [ "$_psp_tag" -eq 5 ] && [ "$_psp_len" -eq 0 ] && [ "$_psp_next" -eq "$_psp_n" ] || return 1
  fi
  # maskGenAlgorithm [1] EXPLICIT AlgorithmIdentifier(MGF1, SHA-256)
  _psp_pos=$_psp_field_next
  crypto.asn1.der_read __x509_psp_fields "$_psp_pos" _psp_tag _psp_off _psp_len _psp_next || return 1
  [ "$_psp_tag" -eq 161 ] || return 1
  _psp_field_next=$_psp_next
  data.array.slice __x509_psp_fields "$_psp_off" "$_psp_len" __x509_psp_mgf
  crypto.asn1.der_read __x509_psp_mgf 0 _psp_tag _psp_off _psp_len _psp_next || return 1
  [ "$_psp_tag" -eq 48 ] || return 1
  data.array.slice __x509_psp_mgf "$_psp_off" "$_psp_len" __x509_psp_mgf_id
  crypto.asn1.der_read __x509_psp_mgf_id 0 _psp_tag _psp_off _psp_len _psp_next || return 1
  [ "$_psp_tag" -eq 6 ] || return 1
  crypto.asn1.oid_text __x509_psp_mgf_id "$_psp_off" "$_psp_len" _psp_inner_oid || return 1
  [ "$_psp_inner_oid" = 1.2.840.113549.1.1.8 ] || return 1
  crypto.asn1.der_read __x509_psp_mgf_id "$_psp_next" _psp_tag _psp_off _psp_len _psp_next || return 1
  [ "$_psp_tag" -eq 48 ] || return 1
  __x509_len __x509_psp_mgf_id _psp_n
  [ "$_psp_next" -eq "$_psp_n" ] || return 1
  data.array.slice __x509_psp_mgf_id "$_psp_off" "$_psp_len" __x509_psp_mgfparam
  crypto.asn1.der_read __x509_psp_mgfparam 0 _psp_tag _psp_off _psp_len _psp_next || return 1
  [ "$_psp_tag" -eq 6 ] || return 1
  crypto.asn1.oid_text __x509_psp_mgfparam "$_psp_off" "$_psp_len" _psp_inner_oid || return 1
  [ "$_psp_inner_oid" = 2.16.840.1.101.3.4.2.1 ] || return 1
  _psp_pos=$_psp_next
  __x509_len __x509_psp_mgfparam _psp_n
  if [ "$_psp_pos" -lt "$_psp_n" ]; then
    crypto.asn1.der_read __x509_psp_mgfparam "$_psp_pos" _psp_tag _psp_off _psp_len _psp_next || return 1
    [ "$_psp_tag" -eq 5 ] && [ "$_psp_len" -eq 0 ] && [ "$_psp_next" -eq "$_psp_n" ] || return 1
  fi
  # saltLength [2] EXPLICIT INTEGER 32; optional trailerField must be 1.
  _psp_pos=$_psp_field_next
  crypto.asn1.der_read __x509_psp_fields "$_psp_pos" _psp_tag _psp_off _psp_len _psp_next || return 1
  [ "$_psp_tag" -eq 162 ] || return 1
  _psp_field_next=$_psp_next
  data.array.slice __x509_psp_fields "$_psp_off" "$_psp_len" __x509_psp_integer
  crypto.asn1.der_read __x509_psp_integer 0 _psp_tag _psp_off _psp_len _psp_next || return 1
  __x509_at __x509_psp_integer "$_psp_off" _psp_n
  [ "$_psp_tag" -eq 2 ] && [ "$_psp_len" -eq 1 ] && [ "$_psp_n" -eq 32 ] || return 1
  _psp_pos=$_psp_field_next
  __x509_len __x509_psp_fields _psp_n
  if [ "$_psp_pos" -lt "$_psp_n" ]; then
    crypto.asn1.der_read __x509_psp_fields "$_psp_pos" _psp_tag _psp_off _psp_len _psp_next || return 1
    [ "$_psp_tag" -eq 163 ] || return 1
    _psp_field_next=$_psp_next
    data.array.slice __x509_psp_fields "$_psp_off" "$_psp_len" __x509_psp_integer
    crypto.asn1.der_read __x509_psp_integer 0 _psp_tag _psp_off _psp_len _psp_next || return 1
    __x509_at __x509_psp_integer "$_psp_off" _psp_n
    __x509_len __x509_psp_integer _psp_next
    [ "$_psp_tag" -eq 2 ] && [ "$_psp_len" -eq 1 ] && [ "$_psp_n" -eq 1 ] && [ "$_psp_next" -eq 0 ] || return 1
    _psp_pos=$_psp_field_next
  fi
  __x509_len __x509_psp_fields _psp_n
  [ "$_psp_pos" -eq "$_psp_n" ]
}

# __crypto_x509_ascii_from_bytes ARRAY OUT   the bytes as text; status 1 unless all are printable ASCII
__crypto_x509_ascii_from_bytes() {
  local __xaf_n __xaf_i=0 __xaf_v
  __x509_len "$1" __xaf_n
  while [ "$__xaf_i" -lt "$__xaf_n" ]; do
    __x509_at "$1" "$__xaf_i" __xaf_v
    [ "$__xaf_v" -ge 32 ] && [ "$__xaf_v" -le 126 ] || return 1
    __xaf_i=$((__xaf_i + 1))
  done
  data.bytes.tostr "$1" "$2"
}

# __crypto_x509_time_to_epoch TEXT OUT   UTCTime (YYMMDDHHMMSSZ, 1950 to 2049) or GeneralizedTime
# (YYYYMMDDHHMMSSZ) as UTC epoch seconds
__crypto_x509_time_to_epoch() {
  local _te_v=$1 _te_y _te_f
  case $_te_v in
    [0123456789][0123456789][0123456789][0123456789][0123456789][0123456789][0123456789][0123456789][0123456789][0123456789][0123456789][0123456789]Z)
      __x509_take 2 "$_te_v" _te_f; __x509_dec "$_te_f" _te_y
      if [ "$_te_y" -lt 50 ]; then _te_y=$((_te_y + 2000)); else _te_y=$((_te_y + 1900)); fi
      _te_v=${_te_v#??} ;;
    [0123456789][0123456789][0123456789][0123456789][0123456789][0123456789][0123456789][0123456789][0123456789][0123456789][0123456789][0123456789][0123456789][0123456789]Z)
      __x509_take 4 "$_te_v" _te_f; __x509_dec "$_te_f" _te_y
      _te_v=${_te_v#????} ;;
    *) return 1 ;;
  esac
  __x509_take 2 "$_te_v" _te_f; __x509_dec "$_te_f" _te_f; local _te_mo=$_te_f
  __x509_take 2 "${_te_v#??}" _te_f; __x509_dec "$_te_f" _te_f; local _te_d=$_te_f
  __x509_take 2 "${_te_v#????}" _te_f; __x509_dec "$_te_f" _te_f; local _te_h=$_te_f
  __x509_take 2 "${_te_v#??????}" _te_f; __x509_dec "$_te_f" _te_f; local _te_mi=$_te_f
  __x509_take 2 "${_te_v#????????}" _te_f; __x509_dec "$_te_f" _te_f; local _te_s=$_te_f
  time.epochutc "$_te_y" "$_te_mo" "$_te_d" "$_te_h" "$_te_mi" "$_te_s" "$2"
}

# __crypto_x509_cert_parse DER_ARRAY   parse a DER certificate into the __CRYPTO_X509_* fields
# (internal: crypto.x509.parse copies them into a map).  Unknown critical extensions are rejected;
# the public keys supported are RSA and EC on P-256 and P-384.
__crypto_x509_cert_parse() { # DER_ARRAY (proxy)
  data.array.isarray __CRYPTO_X509_CERT_SIG || data.array.global __CRYPTO_X509_CERT_SIG   # module state
  data.array.isarray __CRYPTO_X509_CERT_TBS || data.array.global __CRYPTO_X509_CERT_TBS   # module state
  data.array.isarray __CRYPTO_X509_RSA_N || data.array.global __CRYPTO_X509_RSA_N   # module state
  data.array.isarray __CRYPTO_X509_EC_QX || data.array.global __CRYPTO_X509_EC_QX   # module state
  data.array.isarray __CRYPTO_X509_CERT_ISSUER || data.array.global __CRYPTO_X509_CERT_ISSUER   # module state
  data.array.isarray __CRYPTO_X509_CERT_SUBJECT || data.array.global __CRYPTO_X509_CERT_SUBJECT   # module state
  data.array.local __x509_cp_tbs_sigalg_der __x509_cp_tbsalg __x509_cp_valid __x509_cp_timebytes __x509_cp_spki __x509_cp_spkialg __x509_cp_bit __x509_cp_rsa __x509_cp_modbytes __x509_cp_expbytes __x509_cp_extseq __x509_cp_ext __x509_cp_oneext __x509_cp_val __x509_cp_bc __x509_cp_san __x509_cp_namebytes __x509_cp_eku_seq
  local tag off len next p outer_end tbs_start tbs_end sigalg_start issuer_start issuer_end spkialg_end
  local validity_end subject_start subject_end spki_end oid q is_critical ec_width
  local __x509_cp_der=$1 __x509_cp_n __x509_cp_ext_n __x509_cp_san_n __x509_cp_eku_n \
    __x509_cp_v __x509_cp_v2 __x509_cp_time_tag __x509_cp_time_text
  local __x509_cp_name __x509_cp_iphex
  data.array.local __x509_cp_cert __x509_cp_tbs __x509_cp_alg __x509_cp_sigalg_der \
    __x509_cp_tbs_sigalg_der __x509_cp_valid __x509_cp_rsa __x509_cp_spki __x509_cp_bit \
    __x509_cp_san __x509_cp_bc __x509_cp_extseq __x509_cp_ext __x509_cp_val \
    __x509_cp_modbytes __x509_cp_expbytes __x509_cp_tbsalg __x509_cp_timebytes \
    __x509_cp_spkialg __x509_cp_oneext __x509_cp_namebytes __x509_cp_eku_seq
  crypto.asn1.der_read "$__x509_cp_der" 0 tag off len next || { X509_ERROR='invalid DER certificate'; return 1; }
  __x509_len "$__x509_cp_der" __x509_cp_n
  [ "$tag" -eq 48 ] && [ "$next" -eq "$__x509_cp_n" ] || { X509_ERROR='certificate must be one DER sequence'; return 1; }
  data.array.slice "$__x509_cp_der" "$off" "$len" __x509_cp_cert
  crypto.asn1.der_read __x509_cp_cert 0 tag tbs_start len tbs_end || return 1
  [ "$tag" -eq 48 ] || return 1
  data.array.slice __x509_cp_cert "$tbs_start" "$len" __x509_cp_tbs
  p=$tbs_end
  crypto.asn1.der_read __x509_cp_cert "$p" tag off len next || return 1
  [ "$tag" -eq 48 ] || return 1
  data.array.slice __x509_cp_cert "$off" "$len" __x509_cp_alg
  data.array.slice __x509_cp_cert "$p" "$((next - p))" __x509_cp_sigalg_der
  crypto.asn1.der_read __x509_cp_cert "$next" tag off len outer_end || return 1
  __x509_at __x509_cp_cert "$off" __x509_cp_v
  [ "$tag" -eq 3 ] && [ "$len" -gt 1 ] && [ "$__x509_cp_v" -eq 0 ] || return 1
  data.array.slice __x509_cp_cert "$((off + 1))" "$((len - 1))" __CRYPTO_X509_CERT_SIG
  crypto.asn1.der_read __x509_cp_alg 0 tag off len next || return 1
  crypto.asn1.oid_text __x509_cp_alg "$off" "$len" __CRYPTO_X509_CERT_SIG_OID || return 1
  __CRYPTO_X509_CERT_SIG_PSS=0
  case $__CRYPTO_X509_CERT_SIG_OID in
    1.2.840.113549.1.1.5|1.2.840.113549.1.1.11|1.2.840.113549.1.1.12|1.2.840.10045.4.3.2|1.2.840.10045.4.3.3) ;;
    1.2.840.113549.1.1.10)
      __crypto_x509_cert_pss_params_supported __x509_cp_sigalg_der || { X509_ERROR='unsupported RSASSA-PSS certificate parameters'; return 1; }
      __CRYPTO_X509_CERT_SIG_PSS=1 ;;
    *) X509_ERROR="unsupported certificate signature OID $__CRYPTO_X509_CERT_SIG_OID"; return 1 ;;
  esac
  data.array.slice __x509_cp_cert 0 "$tbs_end" __CRYPTO_X509_CERT_TBS
  p=0
  crypto.asn1.der_read __x509_cp_tbs "$p" tag off len next || return 1
  if [ "$tag" -eq 160 ]; then p=$next; fi
  crypto.asn1.der_read __x509_cp_tbs "$p" tag off len next || return 1
  [ "$tag" -eq 2 ] || return 1
  data.array.slice __x509_cp_tbs "$off" "$len" __CRYPTO_X509_CERT_SERIAL
  p=$next
  sigalg_start=$p
  crypto.asn1.der_read __x509_cp_tbs "$p" tag off len next || return 1
  [ "$tag" -eq 48 ] || return 1
  data.array.slice __x509_cp_tbs "$sigalg_start" "$((next - sigalg_start))" __x509_cp_tbs_sigalg_der
  __crypto_na_eq __x509_cp_sigalg_der __x509_cp_tbs_sigalg_der || { X509_ERROR='certificate signature algorithms do not match'; return 1; }
  data.array.slice __x509_cp_tbs "$off" "$len" __x509_cp_tbsalg
  p=$next
  crypto.asn1.der_read __x509_cp_tbsalg 0 tag off len next || return 1
  crypto.asn1.oid_text __x509_cp_tbsalg "$off" "$len" oid || return 1
  [ "$oid" = "$__CRYPTO_X509_CERT_SIG_OID" ] || return 1
  issuer_start=$p
  crypto.asn1.der_read __x509_cp_tbs "$p" tag off len next || return 1
  [ "$tag" -eq 48 ] || return 1
  issuer_end=$next; p=$next
  crypto.asn1.der_read __x509_cp_tbs "$p" tag off len next || return 1
  [ "$tag" -eq 48 ] || return 1
  validity_end=$next
  data.array.slice __x509_cp_tbs "$off" "$len" __x509_cp_valid
  crypto.asn1.der_read __x509_cp_valid 0 tag off len next || return 1
  __x509_cp_time_tag=$tag
  data.array.slice __x509_cp_valid "$off" "$len" __x509_cp_timebytes
  __crypto_x509_ascii_from_bytes __x509_cp_timebytes __x509_cp_time_text || return 1
  __crypto_x509_time_to_epoch "$__x509_cp_time_text" __CRYPTO_X509_NOT_BEFORE || return 1
  crypto.asn1.der_read __x509_cp_valid "$next" tag off len next || return 1
  __x509_cp_time_tag=$tag
  data.array.slice __x509_cp_valid "$off" "$len" __x509_cp_timebytes
  __crypto_x509_ascii_from_bytes __x509_cp_timebytes __x509_cp_time_text || return 1
  __crypto_x509_time_to_epoch "$__x509_cp_time_text" __CRYPTO_X509_NOT_AFTER || return 1
  p=$validity_end; subject_start=$p
  crypto.asn1.der_read __x509_cp_tbs "$p" tag off len next || return 1
  [ "$tag" -eq 48 ] || return 1
  subject_end=$next; p=$next; spki_start=$p
  crypto.asn1.der_read __x509_cp_tbs "$p" tag off len next || return 1
  [ "$tag" -eq 48 ] || return 1
  spki_end=$next
  data.array.slice __x509_cp_tbs "$off" "$len" __x509_cp_spki
  crypto.asn1.der_read __x509_cp_spki 0 tag off len next || return 1
  [ "$tag" -eq 48 ] || return 1
  spkialg_end=$next
  data.array.slice __x509_cp_spki "$off" "$len" __x509_cp_spkialg
  crypto.asn1.der_read __x509_cp_spkialg 0 tag off len next || return 1
  crypto.asn1.oid_text __x509_cp_spkialg "$off" "$len" __CRYPTO_X509_KEY_OID || return 1
  __CRYPTO_X509_KEY_TYPE=
  __CRYPTO_X509_KEY_CURVE=
  if [ "$__CRYPTO_X509_KEY_OID" = 1.2.840.113549.1.1.1 ]; then
    __CRYPTO_X509_KEY_TYPE=rsa
  elif [ "$__CRYPTO_X509_KEY_OID" = 1.2.840.10045.2.1 ]; then
    __CRYPTO_X509_KEY_TYPE=ec
    crypto.asn1.der_read __x509_cp_spkialg "$next" tag off len next || return 1
    crypto.asn1.oid_text __x509_cp_spkialg "$off" "$len" oid || return 1
    case $oid in
      1.2.840.10045.3.1.7) __CRYPTO_X509_KEY_CURVE=p256 ;;
      1.3.132.0.34) __CRYPTO_X509_KEY_CURVE=p384 ;;
      *) X509_ERROR="unsupported EC curve $oid"; return 1 ;;
    esac
  else
    X509_ERROR="unsupported certificate public-key OID $__CRYPTO_X509_KEY_OID"
    return 1
  fi
  crypto.asn1.der_read __x509_cp_spki "$spkialg_end" tag off len next || return 1
  __x509_at __x509_cp_spki "$off" __x509_cp_v
  [ "$tag" -eq 3 ] && [ "$len" -gt 1 ] && [ "$__x509_cp_v" -eq 0 ] || return 1
  data.array.slice __x509_cp_spki "$((off + 1))" "$((len - 1))" __x509_cp_bit
  if [ "$__CRYPTO_X509_KEY_TYPE" = rsa ]; then
    crypto.asn1.der_read __x509_cp_bit 0 tag off len next || return 1
    [ "$tag" -eq 48 ] || return 1
    data.array.slice __x509_cp_bit "$off" "$len" __x509_cp_rsa
    crypto.asn1.der_read __x509_cp_rsa 0 tag off len next || return 1
    [ "$tag" -eq 2 ] || return 1
    data.array.slice __x509_cp_rsa "$off" "$len" __x509_cp_modbytes
    __x509_at __x509_cp_modbytes 0 __x509_cp_v
    if [ "$__x509_cp_v" = 0 ]; then
      data.array.slice __x509_cp_modbytes 1 '' __CRYPTO_X509_RSA_N
    else
      data.array.slice __x509_cp_modbytes 0 '' __CRYPTO_X509_RSA_N
    fi
    crypto.asn1.der_read __x509_cp_rsa "$next" tag off len next || return 1
    [ "$tag" -eq 2 ] || return 1
    data.array.slice __x509_cp_rsa "$off" "$len" __x509_cp_expbytes
    __x509_at __x509_cp_expbytes 0 __x509_cp_v
    if [ "$__x509_cp_v" = 0 ]; then
      data.array.slice __x509_cp_expbytes 1 '' __CRYPTO_X509_RSA_E
    else
      data.array.slice __x509_cp_expbytes 0 '' __CRYPTO_X509_RSA_E
    fi
    data.array.fill __CRYPTO_X509_EC_QX
    data.array.fill __CRYPTO_X509_EC_QY
  else
    case $__CRYPTO_X509_KEY_CURVE in
      p256) ec_width=32 ;;
      p384) ec_width=48 ;;
      *) return 1 ;;
    esac
    __x509_len __x509_cp_bit __x509_cp_n
    __x509_at __x509_cp_bit 0 __x509_cp_v
    [ "$__x509_cp_n" -eq "$((1 + ec_width * 2))" ] && [ "$__x509_cp_v" -eq 4 ] || { X509_ERROR='invalid or unsupported EC public point'; return 1; }
    data.array.slice __x509_cp_bit 1 "$ec_width" __CRYPTO_X509_EC_QX
    data.array.slice __x509_cp_bit "$((1 + ec_width))" "$ec_width" __CRYPTO_X509_EC_QY
    data.array.fill __CRYPTO_X509_RSA_N
    data.array.fill __CRYPTO_X509_RSA_E
  fi
  data.array.slice __x509_cp_tbs "$issuer_start" "$((issuer_end - issuer_start))" __CRYPTO_X509_CERT_ISSUER
  data.array.slice __x509_cp_tbs "$subject_start" "$((subject_end - subject_start))" __CRYPTO_X509_CERT_SUBJECT
  __crypto_na_copy "$__x509_cp_der" __CRYPTO_X509_CERT_DER
  __CRYPTO_X509_CERT_CA=0
  __CRYPTO_X509_DNS_NAMES=
  __CRYPTO_X509_IP_NAMES=
  __CRYPTO_X509_SAN_PRESENT=0
  __CRYPTO_X509_HAS_KEY_USAGE=0
  __CRYPTO_X509_DIGITAL_SIGNATURE=0
  __CRYPTO_X509_KEY_CERT_SIGN=0
  __CRYPTO_X509_HAS_EKU=0
  __CRYPTO_X509_SERVER_AUTH=0
  # Extensions are optional and follow SubjectPublicKeyInfo.
  __x509_len __x509_cp_tbs __x509_cp_n
  p=$spki_end
  if [ "$p" -lt "$__x509_cp_n" ]; then
    crypto.asn1.der_read __x509_cp_tbs "$p" tag off len next || return 1
    [ "$tag" -eq 163 ] || { X509_ERROR='unsupported optional TBSCertificate field'; return 1; }
    data.array.slice __x509_cp_tbs "$off" "$len" __x509_cp_extseq
    crypto.asn1.der_read __x509_cp_extseq 0 tag off len next || return 1
    [ "$tag" -eq 48 ] || return 1
    data.array.slice __x509_cp_extseq "$off" "$len" __x509_cp_ext
    __x509_len __x509_cp_ext __x509_cp_ext_n
    p=0
    while [ "$p" -lt "$__x509_cp_ext_n" ]; do
      crypto.asn1.der_read __x509_cp_ext "$p" tag off len next || return 1
      [ "$tag" -eq 48 ] || return 1
      data.array.slice __x509_cp_ext "$off" "$len" __x509_cp_oneext
      p=$next
      crypto.asn1.der_read __x509_cp_oneext 0 tag off len next || return 1
      [ "$tag" -eq 6 ] || return 1
      crypto.asn1.oid_text __x509_cp_oneext "$off" "$len" oid || return 1
      q=$next; is_critical=0
      crypto.asn1.der_read __x509_cp_oneext "$q" tag off len next || return 1
      if [ "$tag" -eq 1 ]; then
        __x509_at __x509_cp_oneext "$off" __x509_cp_v
        [ "$__x509_cp_v" -ne 0 ] && is_critical=1
        q=$next
        crypto.asn1.der_read __x509_cp_oneext "$q" tag off len next || return 1
      fi
      [ "$tag" -eq 4 ] || return 1
      data.array.slice __x509_cp_oneext "$off" "$len" __x509_cp_val
      case $oid in
        2.5.29.19)
          crypto.asn1.der_read __x509_cp_val 0 tag off len next || return 1
          [ "$tag" -eq 48 ] || return 1
          data.array.slice __x509_cp_val "$off" "$len" __x509_cp_bc
          __x509_len __x509_cp_bc __x509_cp_v2
          if [ "$__x509_cp_v2" -gt 0 ]; then
            crypto.asn1.der_read __x509_cp_bc 0 tag off len next || return 1
            if [ "$tag" -eq 1 ]; then
              __x509_at __x509_cp_bc "$off" __x509_cp_v
              [ "$__x509_cp_v" -ne 0 ] && __CRYPTO_X509_CERT_CA=1
            fi
          fi ;;
        2.5.29.17)
          __CRYPTO_X509_SAN_PRESENT=1
          crypto.asn1.der_read __x509_cp_val 0 tag off len next || return 1
          [ "$tag" -eq 48 ] || return 1
          data.array.slice __x509_cp_val "$off" "$len" __x509_cp_san
          __x509_len __x509_cp_san __x509_cp_san_n
          q=0
          while [ "$q" -lt "$__x509_cp_san_n" ]; do
            crypto.asn1.der_read __x509_cp_san "$q" tag off len next || return 1
            data.array.slice __x509_cp_san "$off" "$len" __x509_cp_namebytes
            if [ "$tag" -eq 130 ]; then
              __crypto_x509_ascii_from_bytes __x509_cp_namebytes __x509_cp_name || return 1
              case $__x509_cp_name in ''|*' '*) X509_ERROR='invalid DNS name in certificate subjectAltName'; return 1 ;; esac
              __CRYPTO_X509_DNS_NAMES="${__CRYPTO_X509_DNS_NAMES:+$__CRYPTO_X509_DNS_NAMES }$__x509_cp_name"
            elif [ "$tag" -eq 135 ] && { [ "$len" -eq 4 ] || [ "$len" -eq 16 ]; }; then
              __crypto_na_tohex __x509_cp_namebytes __x509_cp_iphex || return 1
              __CRYPTO_X509_IP_NAMES="${__CRYPTO_X509_IP_NAMES:+$__CRYPTO_X509_IP_NAMES }$__x509_cp_iphex"
            fi
            q=$next
          done ;;
        2.5.29.15)
          __CRYPTO_X509_HAS_KEY_USAGE=1
          crypto.asn1.der_read __x509_cp_val 0 tag off len next || return 1
          __x509_at __x509_cp_val "$off" __x509_cp_v
          [ "$tag" -eq 3 ] && [ "$len" -ge 2 ] && [ "$__x509_cp_v" -le 7 ] || return 1
          __x509_at __x509_cp_val "$((off + 1))" __x509_cp_v
          [ $((__x509_cp_v & 128)) -ne 0 ] && __CRYPTO_X509_DIGITAL_SIGNATURE=1
          [ $((__x509_cp_v & 4)) -ne 0 ] && __CRYPTO_X509_KEY_CERT_SIGN=1 ;;
        2.5.29.37)
          __CRYPTO_X509_HAS_EKU=1
          crypto.asn1.der_read __x509_cp_val 0 tag off len next || return 1
          [ "$tag" -eq 48 ] || return 1
          data.array.slice __x509_cp_val "$off" "$len" __x509_cp_eku_seq
          __x509_len __x509_cp_eku_seq __x509_cp_eku_n
          q=0
          while [ "$q" -lt "$__x509_cp_eku_n" ]; do
            crypto.asn1.der_read __x509_cp_eku_seq "$q" tag off len next || return 1
            [ "$tag" -eq 6 ] || return 1
            crypto.asn1.oid_text __x509_cp_eku_seq "$off" "$len" oid || return 1
            [ "$oid" = 1.3.6.1.5.5.7.3.1 ] && __CRYPTO_X509_SERVER_AUTH=1
            q=$next
          done ;;
        *) if [ "$is_critical" -ne 0 ]; then X509_ERROR="unsupported critical certificate extension $oid"; return 1; fi ;;
      esac
    done
  fi
  X509_ERROR=
}

# __crypto_x509_tomap MAP   the fields __crypto_x509_cert_parse read last into the data.map MAP (emptied
# first): what crypto.x509.parse documents
__crypto_x509_tomap() {
  local _tm_m=$1 _tm_h _tm_n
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
  _tm_h=; __x509_len __CRYPTO_X509_RSA_N _tm_n; [ "$_tm_n" -eq 0 ] || __crypto_na_tohex __CRYPTO_X509_RSA_N _tm_h
  data.map.set "$_tm_m" rsa_n "$_tm_h"
  _tm_h=; __x509_len __CRYPTO_X509_RSA_E _tm_n; [ "$_tm_n" -eq 0 ] || __crypto_na_tohex __CRYPTO_X509_RSA_E _tm_h
  data.map.set "$_tm_m" rsa_e "$_tm_h"
  _tm_h=; __x509_len __CRYPTO_X509_EC_QX _tm_n; [ "$_tm_n" -eq 0 ] || __crypto_na_tohex __CRYPTO_X509_EC_QX _tm_h
  data.map.set "$_tm_m" ec_x "$_tm_h"
  _tm_h=; __x509_len __CRYPTO_X509_EC_QY _tm_n; [ "$_tm_n" -eq 0 ] || __crypto_na_tohex __CRYPTO_X509_EC_QY _tm_h
  data.map.set "$_tm_m" ec_y "$_tm_h"
  data.map.set "$_tm_m" not_before "$__CRYPTO_X509_NOT_BEFORE"
  data.map.set "$_tm_m" not_after "$__CRYPTO_X509_NOT_AFTER"
  data.map.set "$_tm_m" dns "$__CRYPTO_X509_DNS_NAMES"
  data.map.set "$_tm_m" ip "$__CRYPTO_X509_IP_NAMES"
  data.map.set "$_tm_m" san "$__CRYPTO_X509_SAN_PRESENT"
  data.map.set "$_tm_m" ca "$__CRYPTO_X509_CERT_CA"
  data.map.set "$_tm_m" key_usage "$__CRYPTO_X509_HAS_KEY_USAGE"
  data.map.set "$_tm_m" digital_signature "$__CRYPTO_X509_DIGITAL_SIGNATURE"
  data.map.set "$_tm_m" key_cert_sign "$__CRYPTO_X509_KEY_CERT_SIGN"
  data.map.set "$_tm_m" eku "$__CRYPTO_X509_HAS_EKU"
  data.map.set "$_tm_m" server_auth "$__CRYPTO_X509_SERVER_AUTH"
}

# PEM certificate bundles.
# __crypto_x509_pem_b64 FILE OUT_B64_ARRAY   one element per certificate: its base64 text, checked for
# alphabet and length but not decoded (a CA bundle has over a hundred certificates and a chain
# needs one of them: see __crypto_x509_verify_peer_chain).
__crypto_x509_pem_b64() { # FILE OUT_B64_ARRAY
  local file=$1 line in_pem=0 encoded= __x509_pr_n
  data.array.local __x509_pr_out
  data.array.fill __x509_pr_out
  [ -r "$file" ] || { X509_ERROR="cannot read CA bundle: $file"; return 1; }
  while IFS= read -r line || [ -n "$line" ]; do
    case $line in
      '-----BEGIN CERTIFICATE-----')
        [ "$in_pem" -eq 0 ] || return 1
        in_pem=1; encoded= ;;
      '-----END CERTIFICATE-----')
        [ "$in_pem" -eq 1 ] && [ $((${#encoded} % 4)) -eq 0 ] && [ -n "$encoded" ] || return 1
        case ${encoded%=} in *=?*) return 1 ;; esac
        data.array.push __x509_pr_out "$encoded"
        in_pem=0 ;;
      *)
        if [ "$in_pem" -eq 1 ]; then
          while :; do
            case $line in
              *[[:space:]]*) line=${line%%[[:space:]]*}${line#*[[:space:]]} ;;
              *) break ;;
            esac
          done
          case $line in *[!ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/=]*) return 1 ;; esac
          encoded=$encoded$line
        fi ;;
    esac
  done <"$file"
  __x509_len __x509_pr_out __x509_pr_n
  [ "$in_pem" -eq 0 ] && [ "$__x509_pr_n" -gt 0 ] || { X509_ERROR='CA bundle contains no PEM certificates'; return 1; }
  __crypto_na_copy __x509_pr_out "$2"
}

# __crypto_x509_b64_hex BASE64 OUTVAR   decode to hex: four characters (three bytes) per step, the last
# group possibly padded
__crypto_x509_b64_hex() {
  local _bx_e=$1 _bx_c _bx_h _bx_hex= _bx_ch _bx_a=0 _bx_b=0 _bx_c2=0 _bx_d=0 _bx_n
  _bx_n=$((${#_bx_e} % 4))
  [ "$_bx_n" -eq 0 ] && [ -n "$_bx_e" ] || return 1
  while [ -n "$_bx_e" ]; do
    __x509_take 4 "$_bx_e" _bx_c
    [ ${#_bx_c} -eq 4 ] || return 1
    _bx_e=${_bx_e#????}
    _bx_ch=${_bx_c%"${_bx_c#?}"}; _bx_c=${_bx_c#?}
    __x509_b64val "$_bx_ch" _bx_a || return 1
    _bx_ch=${_bx_c%"${_bx_c#?}"}; _bx_c=${_bx_c#?}
    __x509_b64val "$_bx_ch" _bx_b || return 1
    eval "_bx_h=\$__x509_hex_$(( (_bx_a << 2) | (_bx_b >> 4) ))"; _bx_hex=$_bx_hex$_bx_h
    _bx_ch=${_bx_c%"${_bx_c#?}"}; _bx_c=${_bx_c#?}
    if [ "$_bx_ch" != = ]; then
      __x509_b64val "$_bx_ch" _bx_c2 || return 1
      eval "_bx_h=\$__x509_hex_$(( ((_bx_b & 15) << 4) | (_bx_c2 >> 2) ))"; _bx_hex=$_bx_hex$_bx_h
      _bx_ch=$_bx_c
      if [ "$_bx_ch" != = ]; then
        __x509_b64val "$_bx_ch" _bx_d || return 1
        eval "_bx_h=\$__x509_hex_$(( ((_bx_c2 & 3) << 6) | _bx_d ))"; _bx_hex=$_bx_hex$_bx_h
      fi
    fi
  done
  eval "$2=\$_bx_hex"
}

# __crypto_x509_pem_hex FILE OUT_HEX_ARRAY   every certificate of FILE, decoded: DER as hex
__crypto_x509_pem_hex() { # FILE OUT_HEX_ARRAY
  local _pem_e _pem_hex _pem_i=0 _pem_n
  data.array.local __x509_pem_b64 __x509_pem_out
  data.array.fill __x509_pem_out
  __crypto_x509_pem_b64 "$1" __x509_pem_b64 || return 1
  __x509_len __x509_pem_b64 _pem_n
  while [ "$_pem_i" -lt "$_pem_n" ]; do
    __x509_at __x509_pem_b64 "$_pem_i" _pem_e
    __crypto_x509_b64_hex "$_pem_e" _pem_hex || return 1
    data.array.push __x509_pem_out "$_pem_hex"
    _pem_i=$((_pem_i + 1))
  done
  __crypto_na_copy __x509_pem_out "$2"
}

# __crypto_x509_b64_needles BYTES OUT_ARRAY   three base64 strings, one of which occurs in the base64
# text of any data that contains BYTES
__crypto_x509_b64_needles() {
  local _bn_k=0 _bn_i _bn_v _bn_s _bn_c _bn_src=$1
  local _bn_b0 _bn_b1 _bn_b2
  __x509_len "$_bn_src" _bn_len
  data.array.local __x509_bn_out
  data.array.fill __x509_bn_out
  while [ "$_bn_k" -le 2 ]; do
    _bn_s=
    _bn_i=$_bn_k
    while [ $((_bn_i + 2)) -lt "$_bn_len" ]; do
      __x509_at "$_bn_src" "$_bn_i" _bn_b0
      __x509_at "$_bn_src" "$((_bn_i + 1))" _bn_b1
      __x509_at "$_bn_src" "$((_bn_i + 2))" _bn_b2
      _bn_v=$(( (_bn_b0 << 16) | (_bn_b1 << 8) | _bn_b2 ))
      __x509_b64char $((_bn_v >> 18)) _bn_c; _bn_s=$_bn_s$_bn_c
      __x509_b64char $((_bn_v >> 12 & 63)) _bn_c; _bn_s=$_bn_s$_bn_c
      __x509_b64char $((_bn_v >> 6 & 63)) _bn_c; _bn_s=$_bn_s$_bn_c
      __x509_b64char $((_bn_v & 63)) _bn_c; _bn_s=$_bn_s$_bn_c
      _bn_i=$((_bn_i + 3))
    done
    data.array.push __x509_bn_out "$_bn_s"
    _bn_k=$((_bn_k + 1))
  done
  __crypto_na_copy __x509_bn_out "$2"
}

__crypto_x509_dns_match() { # HOST PATTERN
  local host pattern suffix first
  str.lower "$1" host
  str.lower "$2" pattern
  case $pattern in
    \*.*)
      suffix=${pattern#*.}; first=${host%%.*}
      case $host in
        *.*) ;;
        *) return 1 ;;
      esac
      [ -n "$first" ] || return 1
      case $first in *.*) return 1 ;; esac
      [ "${host#*.}" = "$suffix" ] ;;
    *) [ "$host" = "$pattern" ] ;;
  esac
}

# __crypto_x509_cert_check_time_name HOST   the certificate __crypto_x509_cert_parse read last: now
# within its validity period, and HOST one of its names
__crypto_x509_cert_check_time_name() {
  local _ct_now
  time.now _ct_now || :
  _ct_now=$((_ct_now / 1000000))
  [ "$_ct_now" -ge "$__CRYPTO_X509_NOT_BEFORE" ] && [ "$_ct_now" -le "$__CRYPTO_X509_NOT_AFTER" ] || { X509_ERROR='certificate is outside its validity period'; return 1; }
  __crypto_x509_name_match "$1" "$__CRYPTO_X509_DNS_NAMES" "$__CRYPTO_X509_IP_NAMES" "$__CRYPTO_X509_SAN_PRESENT"
}

# __crypto_x509_name_match HOST DNS_NAMES IP_NAMES SAN   HOST against a certificate's subjectAltName:
# DNS_NAMES and IP_NAMES space-separated (the IP addresses as hex, net.ip.tohex), SAN 1 when the
# certificate has the extension.
__crypto_x509_name_match() {
  local _nm_host _nm_ip _nm_n _nm_ipaddr=0 _nm_ifs=$IFS _nm_glob=0
  str.lower "$1" _nm_host
  case $_nm_host in
    *:*) _nm_ipaddr=1 ;;
    *) __x509_ipv4 "$_nm_host" && _nm_ipaddr=1 ;;
  esac
  case $- in *f*) ;; *) _nm_glob=1; set -f ;; esac
  if [ "$_nm_ipaddr" -eq 1 ]; then
    net.ip.tohex "$_nm_host" _nm_ip || { IFS=$_nm_ifs; [ "$_nm_glob" -eq 1 ] && set +f; X509_ERROR='invalid IP address in URL'; return 1; }
    for _nm_n in $3; do
      str.lower "$_nm_n" _nm_n
      if [ "$_nm_n" = "$_nm_ip" ]; then IFS=$_nm_ifs; [ "$_nm_glob" -eq 1 ] && set +f; return 0; fi
    done
  else
    if [ "${4:-0}" -eq 0 ]; then IFS=$_nm_ifs; [ "$_nm_glob" -eq 1 ] && set +f; X509_ERROR='certificate has no subjectAltName'; return 1; fi
    for _nm_n in $2; do
      if __crypto_x509_dns_match "$_nm_host" "$_nm_n"; then IFS=$_nm_ifs; [ "$_nm_glob" -eq 1 ] && set +f; return 0; fi
    done
  fi
  IFS=$_nm_ifs
  [ "$_nm_glob" -eq 1 ] && set +f
  X509_ERROR='certificate hostname does not match'
  return 1
}

# __crypto_x509_cert_signature_check CHILD_DER ISSUER_KEY_TYPE ISSUER_KEY_1 ISSUER_KEY_2   parse the
# child certificate and check its signature with the issuer's key: rsa N E, or ec X Y (byte arrays)
__crypto_x509_cert_signature_check() {
  local _csc_type=$2 _csc_started=0 _csc_ended=0 _csc_rc=0
  data.array.local __x509_csc_digest
  # Imported here, not at load: a parse, pem_read or hostmatch call needs none of the signature
  # modules.  The aliases are made after this function was read, so call the implementation names.
  shlibs.import crypto.sig.ecdsa crypto.sig.rsa_pkcs1 crypto.sig.rsa_pss
  [ "${TLS_DEBUG:-0}" = 1 ] && time.now _csc_started || :
  __crypto_x509_cert_parse "$1" || return 1
  # SHA-384 for ecdsa-with-SHA384 and sha384WithRSAEncryption, else SHA-256
  case $__CRYPTO_X509_CERT_SIG_OID in
    1.2.840.10045.4.3.3|1.2.840.113549.1.1.12) __crypto_x509_sha384 __CRYPTO_X509_CERT_TBS __x509_csc_digest ;;
    *) __crypto_x509_sha256 __CRYPTO_X509_CERT_TBS __x509_csc_digest ;;
  esac
  case $__CRYPTO_X509_CERT_SIG_OID in
    1.2.840.113549.1.1.11|1.2.840.113549.1.1.12)
      [ "$_csc_type" = rsa ] || { X509_ERROR='certificate signature algorithm does not match issuer key type'; return 1; }
      __crypto_sig_rsa_pkcs1 "$3" "$4" __CRYPTO_X509_CERT_SIG __x509_csc_digest || _csc_rc=1 ;;
    1.2.840.113549.1.1.10)
      [ "$__CRYPTO_X509_CERT_SIG_PSS" -eq 1 ] && [ "$_csc_type" = rsa ] || { X509_ERROR='certificate signature algorithm does not match issuer key type'; return 1; }
      __crypto_sig_rsa_pss "$3" "$4" __CRYPTO_X509_CERT_SIG __x509_csc_digest || _csc_rc=1 ;;
    1.2.840.10045.4.3.2|1.2.840.10045.4.3.3)
      [ "$_csc_type" = ec ] || { X509_ERROR='certificate signature algorithm does not match issuer key type'; return 1; }
      __crypto_sig_ecdsa "$3" "$4" __CRYPTO_X509_CERT_SIG __x509_csc_digest || _csc_rc=1 ;;
    *) X509_ERROR='certificate signature algorithm does not match issuer key type'; return 1 ;;
  esac
  if [ "${TLS_DEBUG:-0}" = 1 ]; then
    time.now _csc_ended || :
    printf 'certificate signature %s (%s) checked in %ds\n' "$__CRYPTO_X509_CERT_SIG_OID" "$_csc_type" "$(( (${_csc_ended:-0} - ${_csc_started:-0}) / 1000000 ))" >&2
  fi
  [ "$_csc_rc" -eq 0 ]
}

# Fast extraction of Subject DER bytes (tag + length + value) without full certificate parsing.
__crypto_x509_cert_subject() { # DER_ARRAY OUT_SUBJECT_ARRAY
  local tag off len next p tbs_start __x509_cs_der=$1 __x509_cs_n
  data.array.local __x509_cs_cert __x509_cs_tbs
  crypto.asn1.der_read "$__x509_cs_der" 0 tag off len next || return 1
  [ "$tag" -eq 48 ] || return 1
  data.array.slice "$__x509_cs_der" "$off" "$len" __x509_cs_cert
  crypto.asn1.der_read __x509_cs_cert 0 tag tbs_start len next || return 1
  [ "$tag" -eq 48 ] || return 1
  data.array.slice __x509_cs_cert "$tbs_start" "$len" __x509_cs_tbs
  p=0
  crypto.asn1.der_read __x509_cs_tbs "$p" tag off len next || return 1
  if [ "$tag" -eq 160 ]; then p=$next; fi
  crypto.asn1.der_read __x509_cs_tbs "$p" tag off len next || return 1; p=$next # serial
  crypto.asn1.der_read __x509_cs_tbs "$p" tag off len next || return 1; p=$next # sigalg
  crypto.asn1.der_read __x509_cs_tbs "$p" tag off len next || return 1; p=$next # issuer
  crypto.asn1.der_read __x509_cs_tbs "$p" tag off len next || return 1; p=$next # validity
  crypto.asn1.der_read __x509_cs_tbs "$p" tag off len next || return 1          # subject
  __x509_len __x509_cs_tbs __x509_cs_n
  data.array.slice __x509_cs_tbs "$p" "$((next - p))" "$2"
}

# Verify a peer chain to a PEM trust bundle, plus the leaf identity.
# __crypto_x509_verify_peer_chain HOST CA_BUNDLE CHAIN [LEAFMAP]   CHAIN: proxy array of DER as hex,
# the leaf first.  The leaf's fields go to the data.map LEAFMAP, when given, once it is parsed.
__crypto_x509_verify_peer_chain() { # HOST CA_BUNDLE CHAIN [LEAFMAP]
  data.array.local __x509_vp_child_issuer __x509_vp_parent_issuer __x509_vp_cand_subject __x509_vp_needles
  local __x509_vp_host=$1 __x509_vp_ca=$2 __x509_vp_leafmap=${4-} __x509_vp_list
  local __x509_vp_depth=0 __x509_vp_i __x509_vp_match=-1 __x509_vp_peer=0 __x509_vp_hex
  local __x509_vp_used=' 0 ' __x509_vp_issuer_type= __x509_vp_cand_hex __x509_vp_n __x509_vp_found
  local __x509_vp_subject __x509_vp_k
  data.array.local __x509_vp_chain __x509_vp_trust_b64 __x509_vp_child_der __x509_vp_parent_der \
    __x509_vp_child_issuer __x509_vp_parent_issuer __x509_vp_saved_n __x509_vp_saved_e \
    __x509_vp_saved_qx __x509_vp_saved_qy __x509_vp_cand_subject __x509_vp_needles
  data.array.join "$3" ' ' __x509_vp_list || return 2
  eval "set -- $__x509_vp_list"
  [ $# -gt 0 ] || { X509_ERROR='no certificates in the chain'; return 1; }
  __crypto_x509_pem_b64 "$__x509_vp_ca" __x509_vp_trust_b64 || return 1
  eval "__x509_vp_hex=\${1}"
  __crypto_na_fromhex "$__x509_vp_hex" __x509_vp_child_der || return 1
  __crypto_x509_cert_parse __x509_vp_child_der || return 1
  [ -z "$__x509_vp_leafmap" ] || __crypto_x509_tomap "$__x509_vp_leafmap" || return 1
  __crypto_x509_cert_check_time_name "$__x509_vp_host" || return 1
  if [ "$__CRYPTO_X509_HAS_EKU" -eq 1 ] && [ "$__CRYPTO_X509_SERVER_AUTH" -eq 0 ]; then
    X509_ERROR='certificate is not valid for server authentication'; return 1
  fi
  if [ "$__CRYPTO_X509_HAS_KEY_USAGE" -eq 1 ] && [ "$__CRYPTO_X509_DIGITAL_SIGNATURE" -eq 0 ]; then
    X509_ERROR='certificate key usage does not permit digital signatures'; return 1
  fi
  data.array.slice __CRYPTO_X509_CERT_ISSUER 0 '' __x509_vp_child_issuer
  while [ "$__x509_vp_depth" -lt 9 ]; do
    # Prefer issuers sent by the server; only scan the CA bundle at the chain end.  A certificate
    # already on the path is not taken again: a self-signed root the server sent along is its own
    # issuer, and must end the path at the CA bundle instead of looping.
    __x509_vp_found=0
    __x509_vp_i=2
    while [ "$__x509_vp_i" -le $# ]; do
      case $__x509_vp_used in *" $__x509_vp_i "*) ;; *)
        eval "__x509_vp_cand_hex=\${$__x509_vp_i}"
        __crypto_na_fromhex "$__x509_vp_cand_hex" __x509_vp_parent_der || continue
        __crypto_x509_cert_parse __x509_vp_parent_der || continue
        data.array.join __x509_vp_child_issuer ' ' __x509_vp_issuer
        data.array.join __CRYPTO_X509_CERT_SUBJECT ' ' __x509_vp_subject
        if [ "$__x509_vp_issuer" = "$__x509_vp_subject" ] && [ "$__CRYPTO_X509_CERT_CA" -eq 1 ] && \
           { [ "$__CRYPTO_X509_HAS_KEY_USAGE" -eq 0 ] || [ "$__CRYPTO_X509_KEY_CERT_SIGN" -eq 1 ]; }; then
          __x509_vp_issuer_type=$__CRYPTO_X509_KEY_TYPE
          __crypto_na_copy __CRYPTO_X509_RSA_N __x509_vp_saved_n
          __crypto_na_copy __CRYPTO_X509_RSA_E __x509_vp_saved_e
          __crypto_na_copy __CRYPTO_X509_EC_QX __x509_vp_saved_qx
          __crypto_na_copy __CRYPTO_X509_EC_QY __x509_vp_saved_qy
          data.array.slice __CRYPTO_X509_CERT_ISSUER 0 '' __x509_vp_parent_issuer
          __x509_vp_peer=$__x509_vp_i
          __x509_vp_found=1
          break
        fi ;;
      esac
      __x509_vp_i=$((__x509_vp_i + 1))
    done
    if [ "$__x509_vp_found" -eq 1 ]; then
      __crypto_na_fromhex "$__x509_vp_hex" __x509_vp_child_der || return 1
      if [ "$__x509_vp_issuer_type" = rsa ]; then
        __crypto_x509_cert_signature_check __x509_vp_child_der rsa __x509_vp_saved_n __x509_vp_saved_e
      else
        __crypto_x509_cert_signature_check __x509_vp_child_der ec __x509_vp_saved_qx __x509_vp_saved_qy
      fi || { X509_ERROR='certificate chain signature verification failed'; return 1; }
      eval "__x509_vp_hex=\${$__x509_vp_peer}"
      __x509_vp_used=$__x509_vp_used$__x509_vp_peer' '
      data.array.slice __x509_vp_parent_issuer 0 '' __x509_vp_child_issuer
      __x509_vp_depth=$((__x509_vp_depth + 1))
      continue
    fi

    # A trust anchor terminates the path; its own signature is not checked.
    __x509_vp_match=-1
    data.array.fill __x509_vp_cand_subject
    data.array.fill __x509_vp_needles
    # Only a certificate that contains the wanted name can have it as its Subject, and that
    # can be seen in its base64 text, so only such certificates are decoded.
    __crypto_x509_b64_needles __x509_vp_child_issuer __x509_vp_needles
    __x509_len __x509_vp_trust_b64 __x509_vp_n
    __x509_vp_i=0
    while [ "$__x509_vp_i" -lt "$__x509_vp_n" ]; do
      __x509_at __x509_vp_trust_b64 "$__x509_vp_i" __x509_vp_list
      __x509_vp_k=0
      __x509_vp_found=0
      while [ "$__x509_vp_k" -lt 3 ]; do
        __x509_at __x509_vp_needles "$__x509_vp_k" __x509_vp_cand_hex
        case $__x509_vp_list in
          *"$__x509_vp_cand_hex"*) [ -z "$__x509_vp_cand_hex" ] || __x509_vp_found=1 ;;
        esac
        __x509_vp_k=$((__x509_vp_k + 1))
      done
      if [ "$__x509_vp_found" -eq 1 ]; then
        __crypto_x509_b64_hex "$__x509_vp_list" __x509_vp_cand_hex || continue
        __crypto_na_fromhex "$__x509_vp_cand_hex" __x509_vp_parent_der || continue
        __crypto_x509_cert_subject __x509_vp_parent_der __x509_vp_cand_subject || continue
        data.array.join __x509_vp_child_issuer ' ' __x509_vp_issuer
        data.array.join __x509_vp_cand_subject ' ' __x509_vp_subject
        if [ "$__x509_vp_issuer" = "$__x509_vp_subject" ]; then
          __crypto_x509_cert_parse __x509_vp_parent_der || continue
          __x509_vp_match=$__x509_vp_i
          break
        fi
      fi
      __x509_vp_i=$((__x509_vp_i + 1))
    done
    [ "$__x509_vp_match" -ge 0 ] || { X509_ERROR='certificate chain does not reach a supplied CA'; return 1; }
    __x509_vp_issuer_type=$__CRYPTO_X509_KEY_TYPE
    __crypto_na_copy __CRYPTO_X509_RSA_N __x509_vp_saved_n
    __crypto_na_copy __CRYPTO_X509_RSA_E __x509_vp_saved_e
    __crypto_na_copy __CRYPTO_X509_EC_QX __x509_vp_saved_qx
    __crypto_na_copy __CRYPTO_X509_EC_QY __x509_vp_saved_qy
    __crypto_na_fromhex "$__x509_vp_hex" __x509_vp_child_der || return 1
    if [ "$__x509_vp_issuer_type" = rsa ]; then
      __crypto_x509_cert_signature_check __x509_vp_child_der rsa __x509_vp_saved_n __x509_vp_saved_e
    else
      __crypto_x509_cert_signature_check __x509_vp_child_der ec __x509_vp_saved_qx __x509_vp_saved_qy
    fi || { X509_ERROR='certificate chain signature verification failed'; return 1; }
    return 0
  done
  X509_ERROR='certificate chain is too deep'
  return 1
}

# The bodies of the public functions (verify, verify_chain, parse, pem_read: one default file each,
# which checks the arguments and calls these).

__crypto_x509_verify_file() { # HOST CABUNDLE CHAINFILE
  local __x509_vf_n
  data.array.local __x509_vf_chain
  X509_ERROR=
  [ -r "$3" ] || { X509_ERROR="cannot read $3"; return 1; }
  __crypto_x509_pem_hex "$3" __x509_vf_chain || { X509_ERROR=${X509_ERROR:-"no certificates in $3"}; return 1; }
  __x509_len __x509_vf_chain __x509_vf_n
  [ "$__x509_vf_n" -gt 0 ] || { X509_ERROR="no certificates in $3"; return 1; }
  __crypto_x509_verify_peer_chain "$1" "$2" __x509_vf_chain
}

__crypto_x509_verify_chain_impl() { # HOST CABUNDLE CHAIN [LEAFMAP]
  data.array.local __x509_vc_chain
  X509_ERROR=
  __crypto_na_in "$3" __x509_vc_chain || return 2
  __crypto_x509_verify_peer_chain "$1" "$2" __x509_vc_chain "${4-}"
}

__crypto_x509_parse_impl() { # DER MAP
  data.array.local __x509_pi_der
  X509_ERROR=
  __crypto_na_in "$1" __x509_pi_der || return 2
  __crypto_x509_cert_parse __x509_pi_der || { X509_ERROR=${X509_ERROR:-'invalid DER certificate'}; return 1; }
  __crypto_x509_tomap "$2"
}

__crypto_x509_pem_read_impl() { # FILE ARRAY
  data.array.local __x509_pri_hex
  X509_ERROR=
  [ -r "$1" ] || { X509_ERROR="cannot read $1"; return 1; }
  __crypto_x509_pem_hex "$1" __x509_pri_hex || { X509_ERROR="no valid PEM certificates in $1"; return 1; }
  __crypto_na_out __x509_pri_hex "$2"
}
