
# See gcmseal for the contract.  bash 4.3+: pure-bash code from bashcurl's bash_crypto.sh (no external
# tools); byte arrays are passed by name (namerefs).
# Written for bash 4.3+: an older bash runs the portable default instead.
if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/crypto/gcmseal"; return; fi

shlibs.import crypto.util crypto.aes

# ---------------------------------------------------------------------------
# GCM / GHASH
# ---------------------------------------------------------------------------

__crypto_gf128_mul() { # X H OUT
  local -n _gm_x=$1 _gm_h=$2 _gm_o=$3
  local -a z=(0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0)
  local -a v=("${_gm_h[@]}")
  local i j bit lsb
  for ((i = 0; i < 128; i++)); do
    bit=$(( (_gm_x[i/8] >> (7 - (i % 8))) & 1 ))
    if (( bit )); then
      for ((j = 0; j < 16; j++)); do z[j]=$((z[j] ^ v[j])); done
    fi
    lsb=$(( v[15] & 1 ))
    for ((j = 15; j > 0; j--)); do
      v[j]=$(( ((v[j] >> 1) | ((v[j-1] & 1) << 7)) & 255 ))
    done
    v[0]=$((v[0] >> 1))
    (( lsb )) && v[0]=$(( v[0] ^ 0xe1 ))
  done
  _gm_o=("${z[@]}")
}

__crypto_ghash() { # H ACC BLOCKS
  local -n _gb_h=$1 _gb_acc=$2 _gb_blocks=$3
  local i j n=${#_gb_blocks[@]}
  local -a blk x prod
  for ((i = 0; i < n; i += 16)); do
    blk=()
    for ((j = 0; j < 16; j++)); do
      if (( i + j < n )); then blk+=("${_gb_blocks[i+j]}"); else blk+=(0); fi
    done
    x=()
    for ((j = 0; j < 16; j++)); do x+=("$(( _gb_acc[j] ^ blk[j] ))"); done
    __crypto_gf128_mul x _gb_h prod
    _gb_acc=("${prod[@]}")
  done
}

__crypto_gcm_tag() { # H AAD CT OUT
  local -n _gt_h=$1 _gt_aad=$2 _gt_ct=$3 _gt_out=$4
  local -a acc=(0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0)
  if (( ${#_gt_aad[@]} > 0 )); then
    __crypto_ghash _gt_h acc _gt_aad
  fi
  if (( ${#_gt_ct[@]} > 0 )); then
    __crypto_ghash _gt_h acc _gt_ct
  fi
  local abits=$(( ${#_gt_aad[@]} * 8 )) cbits=$(( ${#_gt_ct[@]} * 8 ))
  local -a lenblk=(
    $(( (abits >> 56) & 255 )) $(( (abits >> 48) & 255 )) $(( (abits >> 40) & 255 )) $(( (abits >> 32) & 255 ))
    $(( (abits >> 24) & 255 )) $(( (abits >> 16) & 255 )) $(( (abits >> 8) & 255 )) $(( abits & 255 ))
    $(( (cbits >> 56) & 255 )) $(( (cbits >> 48) & 255 )) $(( (cbits >> 40) & 255 )) $(( (cbits >> 32) & 255 ))
    $(( (cbits >> 24) & 255 )) $(( (cbits >> 16) & 255 )) $(( (cbits >> 8) & 255 )) $(( cbits & 255 ))
  )
  local -a lb res x
  __crypto_xor acc lenblk x
  __crypto_gf128_mul x _gt_h res
  _gt_out=("${res[@]}")
}

__crypto_gcm_crypt() { # KEY IV AAD IN OUT TAG
  local -n _gc_key=$1 _gc_iv=$2 _gc_aad=$3 _gc_in=$4 _gc_out=$5 _gc_tag=$6
  local -a _gc_rk _gc_zero16 _gc_h _gc_j0 _gc_counter _gc_result _gc_ks _gc_ekj0 _gc_gtag _gc_finaltag
  __crypto_aes_expand _gc_key _gc_rk
  _gc_zero16=(0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0)
  __crypto_aes_block _gc_zero16 _gc_rk _gc_h

  _gc_j0=("${_gc_iv[@]}" 0 0 0 1)
  _gc_counter=("${_gc_j0[@]}")
  _gc_result=()
  local i j c n=${#_gc_in[@]}
  for ((i = 0; i < n; i += 16)); do
    c=$(( ((_gc_counter[12] << 24) | (_gc_counter[13] << 16) | (_gc_counter[14] << 8) | _gc_counter[15]) + 1 ))
    c=$(( c & 0xffffffff ))
    _gc_counter[12]=$(( (c >> 24) & 255 )); _gc_counter[13]=$(( (c >> 16) & 255 ))
    _gc_counter[14]=$(( (c >> 8) & 255 )); _gc_counter[15]=$(( c & 255 ))
    __crypto_aes_block _gc_counter _gc_rk _gc_ks
    for ((j = 0; j < 16; j++)); do
      (( i + j < n )) && _gc_result+=("$(( _gc_in[i+j] ^ _gc_ks[j] ))")
    done
  done
  _gc_out=("${_gc_result[@]}")

  __crypto_gcm_tag _gc_h _gc_aad _gc_result _gc_gtag
  __crypto_aes_block _gc_j0 _gc_rk _gc_ekj0
  __crypto_xor _gc_gtag _gc_ekj0 _gc_finaltag
  _gc_tag=("${_gc_finaltag[@]}")
}

__crypto_gcm_decrypt() { # KEY IV AAD CT TAG OUT [OKVAR]
  local -n _gd_key=$1 _gd_iv=$2 _gd_aad=$3 _gd_ct=$4 _gd_tag=$5 _gd_out=$6
  local okvar=${7:-}
  local -a _gd_rk _gd_zero16 _gd_h _gd_j0 _gd_counter _gd_pt _gd_ks _gd_ekj0 _gd_gtag _gd_finaltag
  __crypto_aes_expand _gd_key _gd_rk
  _gd_zero16=(0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0)
  __crypto_aes_block _gd_zero16 _gd_rk _gd_h

  _gd_j0=("${_gd_iv[@]}" 0 0 0 1)
  _gd_counter=("${_gd_j0[@]}")
  _gd_pt=()
  local i j c n=${#_gd_ct[@]}
  for ((i = 0; i < n; i += 16)); do
    c=$(( ((_gd_counter[12] << 24) | (_gd_counter[13] << 16) | (_gd_counter[14] << 8) | _gd_counter[15]) + 1 ))
    c=$(( c & 0xffffffff ))
    _gd_counter[12]=$(( (c >> 24) & 255 )); _gd_counter[13]=$(( (c >> 16) & 255 ))
    _gd_counter[14]=$(( (c >> 8) & 255 )); _gd_counter[15]=$(( c & 255 ))
    __crypto_aes_block _gd_counter _gd_rk _gd_ks
    for ((j = 0; j < 16; j++)); do
      (( i + j < n )) && _gd_pt+=("$(( _gd_ct[i+j] ^ _gd_ks[j] ))")
    done
  done
  _gd_out=("${_gd_pt[@]}")

  __crypto_gcm_tag _gd_h _gd_aad _gd_ct _gd_gtag
  __crypto_aes_block _gd_j0 _gd_rk _gd_ekj0
  __crypto_xor _gd_gtag _gd_ekj0 _gd_finaltag

  if [[ -n $okvar ]]; then
    local -n _gd_ok=$okvar
    if __crypto_eq _gd_finaltag _gd_tag; then _gd_ok=1; else _gd_ok=0; fi
  fi
}


# crypto.gcmseal KEY IV AAD PLAINTEXT OUT TAG   AES-128-GCM encryption: ciphertext in OUT, 16-byte tag in TAG
__crypto_gcmseal() {
  [[ $# -eq 6 ]] || return 2
  __crypto_gcm_crypt "$@"
}
