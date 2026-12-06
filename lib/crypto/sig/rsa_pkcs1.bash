# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See rsa_pkcs1.  bash 4.3+.
# Every bash: 3.2 to 4.2 run the versions of the nameref functions at the end of this file.

shlibs.import crypto.sig._common data.bytes.eq_fast data.array.slice data.array.fill data.array.local

# __crypto_sig_rsa_key N_BYTES OUT_LIMBS   the modulus as 26-bit limbs, leading zero bytes dropped;
# status 1 for a modulus of fewer than 64 bytes (512 bits) or more than 2048 bytes
__crypto_sig_rsa_key() {
  local -n _rk_in=$1 _rk_out=$2
  data.array.local _rk_b
  data.array.slice _rk_in 0 '' _rk_b
  while ((${#_rk_b[@]} && _rk_b[0] == 0)); do data.array.slice _rk_b 1 '' _rk_b; done
  ((${#_rk_b[@]} >= 64 && ${#_rk_b[@]} <= 2048)) || return 1
  __crypto_sig_bn_from_bytes _rk_b _rk_out $(( (${#_rk_b[@]} * 8 + 25) / 26 ))
}

__crypto_sig_rsa_pkcs1() { # N E SIGNATURE DIGEST
  (($# == 4)) || return 2
  local -n _rp_nn=$1 _rp_en=$2 _rp_sn=$3 _rp_hn=$4
  data.array.local _rp_nb _rp_e _rp_sig _rp_hash
  data.array.slice _rp_nn 0 '' _rp_nb
  data.array.slice _rp_en 0 '' _rp_e
  data.array.slice _rp_sn 0 '' _rp_sig
  data.array.slice _rp_hn 0 '' _rp_hash
  data.array.local _rp_n=() _rp_em=() _rp_prefix=() _rp_want=() _rp_tail=()
  local _rp_i _rp_ff
  # DigestInfo: the DER of the hash's AlgorithmIdentifier and of an OCTET STRING of its length
  case ${#_rp_hash[@]} in
    32) data.array.fill _rp_prefix 48 49 48 13 6 9 96 134 72 1 101 3 4 2 1 5 0 4 32 ;;     # SHA-256
    48) data.array.fill _rp_prefix 48 65 48 13 6 9 96 134 72 1 101 3 4 2 2 5 0 4 48 ;;     # SHA-384
    *) return 2 ;;
  esac
  ((${#_rp_nb[@]} && ${#_rp_e[@]})) || return 2
  __crypto_sig_rsa_key _rp_nb _rp_n || return 1
  __crypto_sig_rsa_public_op _rp_n _rp_e _rp_sig _rp_em || return 1
  # EM = 00 01 FF..FF 00 DigestInfo, at least eight FF bytes
  _rp_ff=$(( ${#_rp_em[@]} - ${#_rp_prefix[@]} - ${#_rp_hash[@]} - 3 ))
  ((_rp_ff >= 8 && _rp_em[0] == 0 && _rp_em[1] == 1)) || return 1
  for ((_rp_i = 2; _rp_i < 2 + _rp_ff; _rp_i++)); do ((_rp_em[_rp_i] == 255)) || return 1; done
  ((_rp_em[2 + _rp_ff] == 0)) || return 1
  data.array.fill _rp_want "${_rp_prefix[@]}" "${_rp_hash[@]}"
  data.array.slice _rp_em "$((3 + _rp_ff))" '' _rp_tail
  data.bytes.eq_fast _rp_want _rp_tail
}

# ---------------------------------------------------------------------------
# bash 3.2 to 4.2 have no namerefs: the functions above that take arrays by name with "local -n"
# are defined again here, copying the arrays with eval (as the former bash 3.2 default did).
# Everything else in this file is shared by every bash.
# ---------------------------------------------------------------------------
# (imported in a command of its own: an alias expands only in code read after it)
if shlibs.bashbefore 4 3; then
shlibs.import crypto.util crypto.sig._common
fi
if shlibs.bashbefore 4 3; then

# __crypto_sig_rsa_key N_BYTES OUT_LIMBS   the modulus as 26-bit limbs, leading zero bytes dropped;
# status 1 for a modulus of fewer than 64 bytes (512 bits) or more than 2048 bytes
__crypto_sig_rsa_key() {
  local -a _rk_b
  eval "_rk_b=(\"\${$1[@]}\")"
  while ((${#_rk_b[@]} && _rk_b[0] == 0)); do _rk_b=("${_rk_b[@]:1}"); done
  ((${#_rk_b[@]} >= 64 && ${#_rk_b[@]} <= 2048)) || return 1
  __crypto_sig_bn_from_bytes _rk_b "$2" $(( (${#_rk_b[@]} * 8 + 25) / 26 ))
}

__crypto_sig_rsa_pkcs1() { # N E SIGNATURE DIGEST
  [ $# -eq 4 ] || return 2
  shlibs.isvarname "$1" "$2" "$3" "$4" || return 2
  local -a _rp_nb _rp_e _rp_sig _rp_hash _rp_n=() _rp_em=() _rp_prefix=() _rp_want=() _rp_tail=()
  __crypto_na_in "$1" _rp_nb; __crypto_na_in "$2" _rp_e; __crypto_na_in "$3" _rp_sig; __crypto_na_in "$4" _rp_hash
  local _rp_i _rp_ff
  # DigestInfo: the DER of the hash's AlgorithmIdentifier and of an OCTET STRING of its length
  case ${#_rp_hash[@]} in
    32) _rp_prefix=(48 49 48 13 6 9 96 134 72 1 101 3 4 2 1 5 0 4 32) ;;     # SHA-256
    48) _rp_prefix=(48 65 48 13 6 9 96 134 72 1 101 3 4 2 2 5 0 4 48) ;;     # SHA-384
    *) return 2 ;;
  esac
  ((${#_rp_nb[@]} && ${#_rp_e[@]})) || return 2
  __crypto_sig_rsa_key _rp_nb _rp_n || return 1
  __crypto_sig_rsa_public_op _rp_n _rp_e _rp_sig _rp_em || return 1
  # EM = 00 01 FF..FF 00 DigestInfo, at least eight FF bytes
  _rp_ff=$(( ${#_rp_em[@]} - ${#_rp_prefix[@]} - ${#_rp_hash[@]} - 3 ))
  ((_rp_ff >= 8 && _rp_em[0] == 0 && _rp_em[1] == 1)) || return 1
  for ((_rp_i = 2; _rp_i < 2 + _rp_ff; _rp_i++)); do ((_rp_em[_rp_i] == 255)) || return 1; done
  ((_rp_em[2 + _rp_ff] == 0)) || return 1
  _rp_want=("${_rp_prefix[@]}" "${_rp_hash[@]}")
  _rp_tail=("${_rp_em[@]:$((3 + _rp_ff))}")
  __crypto_na_eq _rp_want _rp_tail
}
fi
