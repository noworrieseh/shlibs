
# See aes for the contract.  bash 4.3+: pure-bash code from bashcurl's bash_crypto.sh (no external
# tools); byte arrays are passed by name (namerefs).
# Written for bash 4.3+: an older bash runs the portable default instead.
if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/crypto/aes"; return; fi

shlibs.import crypto.util

# ---------------------------------------------------------------------------
# AES-128 (encryption direction; GCM only needs AES encryption)
# ---------------------------------------------------------------------------

__CRYPTO_SBOX_HEX="637c777bf26b6fc53001672bfed7ab76ca82c97dfa5947f0add4a2af9ca472c0b7fd9326363ff7cc34a5e5f171d8311504c723c31896059a071280e2eb27b27509832c1a1b6e5aa0523bd6b329e32f8453d100ed20fcb15b6acbbe394a4c58cfd0efaafb434d338545f9027f503c9fa851a3408f929d38f5bcb6da2110fff3d2cd0c13ec5f974417c4a77e3d645d197360814fdc222a908846eeb814de5e0bdbe0323a0a4906245cc2d3ac629195e479e7c8376d8dd54ea96c56f4ea657aae08ba78252e1ca6b4c6e8dd741f4bbd8b8a703eb5664803f60e613557b986c11d9ee1f8981169d98e949b1e87e9ce5528df8ca1890dbfe6426841992d0fb054bb16"

__crypto_aes_init() {
  [[ -n ${__CRYPTO_SBOX[0]:-} ]] && return 0
  local i x r
  for ((i = 0; i < 256; i++)); do
    __CRYPTO_SBOX[i]=$((16#${__CRYPTO_SBOX_HEX:i*2:2}))
    x=$i
    r=$(( (x << 1) & 255 ))
    (( x & 0x80 )) && r=$(( r ^ 0x1b ))
    __CRYPTO_XTIME[i]=$r
  done
}

__CRYPTO_RCON=(0x00 0x01 0x02 0x04 0x08 0x10 0x20 0x40 0x80 0x1b 0x36)

__crypto_aes_expand() { # KEY16 OUT_RK
  __crypto_aes_init
  local -n _ke_key=$1 _ke_rk=$2
  local i
  local -a w=("${_ke_key[@]}")
  local rcon_idx=1
  local t0 t1 t2 t3 tmp
  for ((i = 4; i < 44; i++)); do
    t0=${w[(i-1)*4+0]} t1=${w[(i-1)*4+1]} t2=${w[(i-1)*4+2]} t3=${w[(i-1)*4+3]}
    if (( i % 4 == 0 )); then
      tmp=$t0
      t0=$(( __CRYPTO_SBOX[t1] ^ __CRYPTO_RCON[rcon_idx] ))
      t1=${__CRYPTO_SBOX[t2]}
      t2=${__CRYPTO_SBOX[t3]}
      t3=${__CRYPTO_SBOX[tmp]}
      rcon_idx=$((rcon_idx + 1))
    fi
    w[i*4+0]=$(( w[(i-4)*4+0] ^ t0 ))
    w[i*4+1]=$(( w[(i-4)*4+1] ^ t1 ))
    w[i*4+2]=$(( w[(i-4)*4+2] ^ t2 ))
    w[i*4+3]=$(( w[(i-4)*4+3] ^ t3 ))
  done
  _ke_rk=("${w[@]}")
}

__crypto_aes_xtime() {
  local x=$1 r
  r=$(( (x << 1) & 255 ))
  (( x & 0x80 )) && r=$(( r ^ 0x1b ))
  printf '%d' "$r"
}

__crypto_aes_block() { # IN16 RK176 OUT16
  __crypto_aes_init
  local -n _ae_in=$1 _ae_rk=$2 _ae_out=$3
  local -a s=("${_ae_in[@]}")
  local i r c
  for ((i = 0; i < 16; i++)); do s[i]=$(( s[i] ^ _ae_rk[i] )); done

  local t1 t2 t3 a0 a1 a2 a3 tt x0 x1 x2 x3 base
  for ((r = 1; r <= 10; r++)); do
    for ((i = 0; i < 16; i++)); do s[i]=${__CRYPTO_SBOX[s[i]]}; done

    t1=${s[1]}; s[1]=${s[5]}; s[5]=${s[9]}; s[9]=${s[13]}; s[13]=$t1
    t1=${s[2]}; t2=${s[6]}; s[2]=${s[10]}; s[6]=${s[14]}; s[10]=$t1; s[14]=$t2
    t1=${s[3]}; t2=${s[7]}; t3=${s[11]}
    s[3]=${s[15]}; s[7]=$t1; s[11]=$t2; s[15]=$t3

    if (( r != 10 )); then
      for ((c = 0; c < 4; c++)); do
        a0=${s[c*4+0]} a1=${s[c*4+1]} a2=${s[c*4+2]} a3=${s[c*4+3]}
        tt=$(( a0 ^ a1 ^ a2 ^ a3 ))
        x0=${__CRYPTO_XTIME[$((a0 ^ a1))]}
        x1=${__CRYPTO_XTIME[$((a1 ^ a2))]}
        x2=${__CRYPTO_XTIME[$((a2 ^ a3))]}
        x3=${__CRYPTO_XTIME[$((a3 ^ a0))]}
        s[c*4+0]=$(( a0 ^ tt ^ x0 ))
        s[c*4+1]=$(( a1 ^ tt ^ x1 ))
        s[c*4+2]=$(( a2 ^ tt ^ x2 ))
        s[c*4+3]=$(( a3 ^ tt ^ x3 ))
      done
    fi

    base=$((r * 16))
    for ((i = 0; i < 16; i++)); do s[i]=$(( s[i] ^ _ae_rk[base+i] )); done
  done
  _ae_out=("${s[@]}")
}


# crypto.aes KEY BLOCK OUT   encrypt one 16-byte BLOCK with the 16-byte KEY (AES-128)
__crypto_aes() {
  [[ $# -eq 3 ]] || return 2
  local -a __crypto_aes_rk
  __crypto_aes_expand "$1" __crypto_aes_rk
  __crypto_aes_block "$2" __crypto_aes_rk "$3"
}
