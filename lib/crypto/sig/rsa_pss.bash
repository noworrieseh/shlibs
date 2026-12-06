# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.local

# See rsa_pss.  bash 4.3+.
# Every bash: 3.2 to 4.2 run the versions of the nameref functions at the end of this file.

shlibs.import crypto.sig._common crypto.sig.rsa_pkcs1 data.bytes.eq_fast crypto.hash.sha256.bytes \
  data.array.slice data.array.clear data.array.fill data.array.local

__crypto_sig_mgf1_sha256() { # SEED LENGTH OUT
  local -n _mg_seed=$1 _mg_out=$3
  local needed=$2 counter take
  data.array.local msg=() digest=() _mg_take=()
  data.array.clear _mg_out; counter=0
  while ((${#_mg_out[@]}<needed)); do
    data.array.fill msg "${_mg_seed[@]}" $(((counter>>24)&255)) $(((counter>>16)&255)) $(((counter>>8)&255)) $((counter&255))
    crypto.hash.sha256.bytes msg digest
    take=${#digest[@]}; (( ${#_mg_out[@]}+take>needed )) && take=$((needed-${#_mg_out[@]}))
    data.array.slice digest 0 "$take" _mg_take
    data.array.fill _mg_out "${_mg_out[@]}" "${_mg_take[@]}"; counter=$((counter+1))
  done
}

__crypto_sig_rsa_pss() { # N E SIGNATURE DIGEST
  (($# == 4)) || return 2
  local -n _ps_nn=$1 _ps_en=$2 _ps_sn=$3 _ps_hn=$4
  data.array.local _ps_nb _ps_e _ps_sig _ps_mhash
  data.array.slice _ps_nn 0 '' _ps_nb
  data.array.slice _ps_en 0 '' _ps_e
  data.array.slice _ps_sn 0 '' _ps_sig
  data.array.slice _ps_hn 0 '' _ps_mhash
  data.array.local _ps_n=() _ps_em=() _ps_masked=() _ps_mask=() _ps_db=() _ps_salt=() _ps_h=() _ps_mp=() _ps_check=()
  local _ps_top _ps_nbits=0 _ps_embits _ps_emlen _ps_dblen _ps_hlen=32 _ps_unused _ps_i
  ((${#_ps_mhash[@]} == 32 && ${#_ps_nb[@]} && ${#_ps_e[@]})) || return 2
  __crypto_sig_rsa_key _ps_nb _ps_n || return 1
  _ps_top=${_ps_n[${#_ps_n[@]}-1]}
  while ((_ps_top)); do _ps_nbits=$((_ps_nbits+1)); _ps_top=$((_ps_top>>1)); done
  _ps_embits=$(((${#_ps_n[@]}-1)*26+_ps_nbits-1))
  __crypto_sig_rsa_public_op _ps_n _ps_e _ps_sig _ps_em || return 1
  # EM = maskedDB || H || BC; DB = PS (zeros) || 01 || salt; salt of 32 bytes
  _ps_emlen=${#_ps_em[@]}; _ps_dblen=$((_ps_emlen-_ps_hlen-1))
  ((_ps_dblen>=33 && _ps_em[_ps_emlen-1]==188)) || return 1
  data.array.slice _ps_em "$_ps_dblen" "$_ps_hlen" _ps_h
  data.array.slice _ps_em 0 "$_ps_dblen" _ps_masked
  __crypto_sig_mgf1_sha256 _ps_h "$_ps_dblen" _ps_mask || return 1
  _ps_db=(); for ((_ps_i=0;_ps_i<_ps_dblen;_ps_i++)); do _ps_db+=("$((_ps_masked[_ps_i]^_ps_mask[_ps_i]))"); done
  _ps_unused=$((8*_ps_emlen-_ps_embits)); ((_ps_unused==0)) || _ps_db[0]=$((_ps_db[0] & (255 >> _ps_unused)))
  ((_ps_unused==0 || (_ps_masked[0] >> (8-_ps_unused))==0)) || return 1
  _ps_i=0; while ((_ps_i<_ps_dblen-33 && _ps_db[_ps_i]==0)); do _ps_i=$((_ps_i+1)); done
  ((_ps_i==_ps_dblen-33 && _ps_db[_ps_i]==1)) || return 1
  data.array.slice _ps_db "$((_ps_i+1))" '' _ps_salt
  (( ${#_ps_salt[@]}==32 )) || return 1
  data.array.fill _ps_mp 0 0 0 0 0 0 0 0 "${_ps_mhash[@]}" "${_ps_salt[@]}"
  crypto.hash.sha256.bytes _ps_mp _ps_check
  data.bytes.eq_fast _ps_h _ps_check
}

# ---------------------------------------------------------------------------
# bash 3.2 to 4.2 have no namerefs: the functions above that take arrays by name with "local -n"
# are defined again here, copying the arrays with eval (as the former bash 3.2 default did).
# Everything else in this file is shared by every bash.
# ---------------------------------------------------------------------------
# (imported in a command of its own: an alias expands only in code read after it)
if shlibs.bashbefore 4 3; then
shlibs.import crypto.util crypto.sig._common crypto.sig.rsa_pkcs1 crypto.hash.sha256.bytes
fi
if shlibs.bashbefore 4 3; then

# __crypto_sig_sha256 IN OUT   crypto.hash.sha256.bytes on native arrays
__crypto_sig_sha256() { __crypto_na_out "$1" "$1"; crypto.hash.sha256.bytes "$1" "$2" || return; __crypto_na_sync "$2"; }

__crypto_sig_mgf1_sha256() { # SEED LENGTH OUT
  local -a _mg_seed _mg_out=() _mg_msg=() _mg_digest=()
  eval "_mg_seed=(\"\${$1[@]}\")"
  local _mg_needed=$2 _mg_counter=0 _mg_take
  while ((${#_mg_out[@]}<_mg_needed)); do
    _mg_msg=("${_mg_seed[@]}" $(((_mg_counter>>24)&255)) $(((_mg_counter>>16)&255)) $(((_mg_counter>>8)&255)) $((_mg_counter&255)))
    __crypto_sig_sha256 _mg_msg _mg_digest
    _mg_take=${#_mg_digest[@]}; (( ${#_mg_out[@]}+_mg_take>_mg_needed )) && _mg_take=$((_mg_needed-${#_mg_out[@]}))
    _mg_out+=("${_mg_digest[@]:0:_mg_take}"); _mg_counter=$((_mg_counter+1))
  done
  eval "$3=(\"\${_mg_out[@]}\")"
}

__crypto_sig_rsa_pss() { # N E SIGNATURE DIGEST
  [ $# -eq 4 ] || return 2
  shlibs.isvarname "$1" "$2" "$3" "$4" || return 2
  local -a _ps_nb _ps_e _ps_sig _ps_mhash
  __crypto_na_in "$1" _ps_nb; __crypto_na_in "$2" _ps_e; __crypto_na_in "$3" _ps_sig; __crypto_na_in "$4" _ps_mhash
  local -a _ps_n=() _ps_em=() _ps_masked=() _ps_mask=() _ps_db=() _ps_salt=() _ps_h=() _ps_mp=() _ps_check=()
  local _ps_top _ps_nbits=0 _ps_embits _ps_emlen _ps_dblen _ps_hlen=32 _ps_unused _ps_i
  ((${#_ps_mhash[@]} == 32 && ${#_ps_nb[@]} && ${#_ps_e[@]})) || return 2
  __crypto_sig_rsa_key _ps_nb _ps_n || return 1
  _ps_top=${_ps_n[${#_ps_n[@]}-1]}
  while ((_ps_top)); do _ps_nbits=$((_ps_nbits+1)); _ps_top=$((_ps_top>>1)); done
  _ps_embits=$(((${#_ps_n[@]}-1)*26+_ps_nbits-1))
  __crypto_sig_rsa_public_op _ps_n _ps_e _ps_sig _ps_em || return 1
  # EM = maskedDB || H || BC; DB = PS (zeros) || 01 || salt; salt of 32 bytes
  _ps_emlen=${#_ps_em[@]}; _ps_dblen=$((_ps_emlen-_ps_hlen-1))
  ((_ps_dblen>=33 && _ps_em[_ps_emlen-1]==188)) || return 1
  _ps_h=("${_ps_em[@]:_ps_dblen:_ps_hlen}"); _ps_masked=("${_ps_em[@]:0:_ps_dblen}")
  __crypto_sig_mgf1_sha256 _ps_h "$_ps_dblen" _ps_mask || return 1
  _ps_db=(); for ((_ps_i=0;_ps_i<_ps_dblen;_ps_i++)); do _ps_db+=("$((_ps_masked[_ps_i]^_ps_mask[_ps_i]))"); done
  _ps_unused=$((8*_ps_emlen-_ps_embits)); ((_ps_unused==0)) || _ps_db[0]=$((_ps_db[0] & (255 >> _ps_unused)))
  ((_ps_unused==0 || (_ps_masked[0] >> (8-_ps_unused))==0)) || return 1
  _ps_i=0; while ((_ps_i<_ps_dblen-33 && _ps_db[_ps_i]==0)); do _ps_i=$((_ps_i+1)); done
  ((_ps_i==_ps_dblen-33 && _ps_db[_ps_i]==1)) || return 1
  _ps_salt=("${_ps_db[@]:$((_ps_i+1))}")
  (( ${#_ps_salt[@]}==32 )) || return 1
  _ps_mp=(0 0 0 0 0 0 0 0 "${_ps_mhash[@]}" "${_ps_salt[@]}")
  __crypto_sig_sha256 _ps_mp _ps_check
  __crypto_na_eq _ps_h _ps_check
}
fi
