shlibs.import data.array.local

# See rsa_pkcs1.  sh (dash): byte arrays are data.array.* proxies and the modular exponentiation is
# the generated arithmetic of crypto.sig._common.sh.
shlibs.import crypto.util crypto.sig._common data.array.concat data.array.get \
  data.array.length data.array.slice data.bytes.eq

# crypto.sig.rsa_pkcs1 N E SIGNATURE DIGEST   check the RSASSA-PKCS1-v1_5 signature SIGNATURE (RFC 8017,
# 8.2.2) of the message whose hash is DIGEST, made with the RSA public key (N, E): the modulus and the
# public exponent, big-endian (leading zero bytes are ignored).  DIGEST is a SHA-256 (32 bytes) or
# SHA-384 (48 bytes) hash, which also says which DigestInfo the signature must hold.  Status 0 valid;
# 1 invalid (a wrong signature or padding, a signature not below N, a modulus of fewer than 512 or
# more than 16384 bits, an even one); 2 for not four arguments, a bad name, an empty N or E, or a
# DIGEST of another length.  All arguments are names of byte arrays.

# __crypto_sig_rsa_key N_BYTES OUT_LIMBS   the modulus as 26-bit limbs, leading zero bytes dropped;
# status 1 for a modulus of fewer than 64 bytes (512 bits) or more than 2048 bytes
__crypto_sig_rsa_key() {
  data.array.local __rk_trim
  local __rk_name=$1 __rk_n __rk_start=0 __rk_v __rk_len
  data.array.length "$__rk_name" __rk_n || return 2
  [ "$__rk_n" -gt 0 ] || return 1
  while [ "$__rk_start" -lt "$__rk_n" ]; do
    eval "__rk_v=\${${__rk_name}__a_$__rk_start:-0}"
    [ "$__rk_v" -eq 0 ] || break
    __rk_start=$((__rk_start + 1))
  done
  __rk_len=$((__rk_n - __rk_start))
  [ "$__rk_len" -ge 64 ] && [ "$__rk_len" -le 2048 ] || return 1
  data.array.slice "$__rk_name" "$__rk_start" '' __rk_trim || return 2
  __crypto_sig_bn_from_bytes __rk_trim "$2" $(( (__rk_len * 8 + 25) / 26 ))
}

__crypto_sig_rsa_pkcs1() { # N E SIGNATURE DIGEST
  data.array.local __rp_em __rp_want __rp_tail
  [ $# -eq 4 ] || return 2
  shlibs.isvarname "$1" "$2" "$3" "$4" || return 2
  local __rp_nb=$1 __rp_e=$2 __rp_sig=$3 __rp_hash=$4
  local __rp_hlen __rp_nn __rp_en __rp_ff __rp_i __rp_v __rp_prefix __rp_prefix_n
  data.array.length "$__rp_hash" __rp_hlen || return 2
  # DigestInfo: the DER of the hash's AlgorithmIdentifier and of an OCTET STRING of its length
  case $__rp_hlen in
    32) __rp_prefix='48 49 48 13 6 9 96 134 72 1 101 3 4 2 1 5 0 4 32'; __rp_prefix_n=19 ;;    # SHA-256
    48) __rp_prefix='48 65 48 13 6 9 96 134 72 1 101 3 4 2 2 5 0 4 48'; __rp_prefix_n=19 ;;    # SHA-384
    *) return 2 ;;
  esac
  data.array.length "$__rp_nb" __rp_nn || return 2
  data.array.length "$__rp_e" __rp_en || return 2
  [ "$__rp_nn" -gt 0 ] && [ "$__rp_en" -gt 0 ] || return 2
  __crypto_sig_rsa_key "$__rp_nb" __rp_n || return 1
  __crypto_sig_rsa_public_op __rp_n "$__rp_e" "$__rp_sig" __rp_em || return 1
  # EM = 00 01 FF..FF 00 DigestInfo, at least eight FF bytes
  data.array.length __rp_em __rp_emlen || return 2
  __rp_ff=$((__rp_emlen - __rp_prefix_n - __rp_hlen - 3))
  [ "$__rp_ff" -ge 8 ] || return 1
  data.array.get __rp_em 0 __rp_v || return 2; [ "$__rp_v" -eq 0 ] || return 1
  data.array.get __rp_em 1 __rp_v || return 2; [ "$__rp_v" -eq 1 ] || return 1
  __rp_i=2
  while [ "$__rp_i" -lt $((2 + __rp_ff)) ]; do
    data.array.get __rp_em "$__rp_i" __rp_v || return 2
    [ "$__rp_v" -eq 255 ] || return 1
    __rp_i=$((__rp_i + 1))
  done
  data.array.get __rp_em "$((2 + __rp_ff))" __rp_v || return 2; [ "$__rp_v" -eq 0 ] || return 1
  eval "set -- $__rp_prefix"
  data.array.fill __rp_want "$@" || return 2
  data.array.concat __rp_want "$__rp_hash" || return 2
  data.array.slice __rp_em "$((3 + __rp_ff))" '' __rp_tail || return 2
  data.bytes.eq __rp_want __rp_tail
}
