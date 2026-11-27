shlibs.import data.array.local

# See rsa_pss.  bash 4.3+.
# Written for bash 4.3+: an older bash runs the portable default instead.
if shlibs.bashbefore 4 3; then return 1; fi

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
