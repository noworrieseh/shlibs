# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# AES-128 encryption (pure Bash)
#
# Every bash: 4.3 and later take the byte arrays by name (namerefs); 3.2 to 4.2 use the versions of
# __crypto_cipher_aes_expandw and __crypto_cipher_aes at the end of this file, which copy them with
# eval.  The tables and the generated encryption are shared.  __crypto_cipher_aes_expand,
# __crypto_cipher_aes_block and __crypto_cipher_aes_block1 (none of them used by the library) need
# bash 4.3.  The portable default (aes) is the scalar version that dash runs.
#
# See aes for the contract.
#
# Performance design (see DESIGN.md): the state is four 32-bit words and a round is four T-table
# lookups per word.  The whole encryption (all ten rounds, unrolled, round-key indices literal) is
# one arithmetic expression, __CRYPTO_CIPHER_AES_ENC, generated once; a caller evaluates it inline with
# "((__CRYPTO_CIPHER_AES_ENC))", so a block costs one command and no function call.  It works on the
# caller's variables, by name (bash's dynamic scoping):
#     _ae_k            array of the 44 round-key words (__crypto_cipher_aes_expandw)
#     _ae_x0.._ae_x3   the block as big-endian words; replaced by the encrypted block
#     _ae_y0.._ae_y3   scratch
# gcmseal.bash uses it this way for every counter block.


# ---------------------------------------------------------------------------
# AES lookup tables
# ---------------------------------------------------------------------------

__CRYPTO_CIPHER_SBOX_HEX="637c777bf26b6fc53001672bfed7ab76ca82c97dfa5947f0add4a2af9ca472c0b7fd9326363ff7cc34a5e5f171d8311504c723c31896059a071280e2eb27b27509832c1a1b6e5aa0523bd6b329e32f8453d100ed20fcb15b6acbbe394a4c58cfd0efaafb434d338545f9027f503c9fa851a3408f929d38f5bcb6da2110fff3d2cd0c13ec5f974417c4a77e3d645d197360814fdc222a908846eeb814de5e0bdbe0323a0a4906245cc2d3ac629195e479e7c8376d8dd54ea96c56f4ea657aae08ba78252e1ca6b4c6e8dd741f4bbd8b8a703eb5664803f60e613557b986c11d9ee1f8981169d98e949b1e87e9ce5528df8ca1890dbfe6426841992d0fb054bb16"

__CRYPTO_CIPHER_RCON=(0x00 0x01 0x02 0x04 0x08 0x10 0x20 0x40 0x80 0x1b 0x36)

__crypto_cipher_aes_xtime() {
  local x=$1 r
  r=$(((x << 1) & 255))
  ((x & 0x80)) && r=$((r ^ 0x1b))
  printf '%d' "$r"
}

__crypto_cipher_aes_init() {
  [[ -n ${__CRYPTO_SBOX[0]:-} ]] && return 0

  local i x r

  for ((i=0; i<256; i++)); do
    __CRYPTO_SBOX[i]=$((16#${__CRYPTO_CIPHER_SBOX_HEX:i*2:2}))

    x=$i
    r=$(((x << 1) & 255))
    ((x & 0x80)) && r=$((r ^ 0x1b))

    __CRYPTO_XTIME[i]=$r
  done
}


__crypto_cipher_aes_ttable_init() {
  [[ -n ${__CRYPTO_T0[0]:-} ]] && return 0

  __crypto_cipher_aes_init

  local i s s2 s3

  for ((i=0; i<256; i++)); do
    s=${__CRYPTO_SBOX[i]}
    s2=${__CRYPTO_XTIME[s]}
    s3=$((s2 ^ s))

    __CRYPTO_T0[i]=$(((s2 << 24) | (s << 16) | (s << 8) | s3))
    __CRYPTO_T1[i]=$(((s3 << 24) | (s2 << 16) | (s << 8) | s))
    __CRYPTO_T2[i]=$(((s << 24) | (s3 << 16) | (s2 << 8) | s))
    __CRYPTO_T3[i]=$(((s << 24) | (s << 16) | (s3 << 8) | s2))
  done

  # __CRYPTO_CIPHER_AES_ENC (see the top of this file).  Rounds 1-9 go x -> y -> x ... so nothing is
  # copied; after round 9 the state is in y, and the last round (no MixColumns: plain S-box)
  # puts it back in x.  A state word is never negative, so ">>24" needs no mask.
  local r a=_ae_x b=_ae_y t e="_ae_x0^=_ae_k[0],_ae_x1^=_ae_k[1],_ae_x2^=_ae_k[2],_ae_x3^=_ae_k[3]"
  for ((r = 1; r <= 9; r++)); do
    for ((i = 0; i < 4; i++)); do
      e+=",${b}$i=__CRYPTO_T0[${a}$i>>24]^__CRYPTO_T1[${a}$(( (i + 1) & 3 ))>>16&255]"
      e+="^__CRYPTO_T2[${a}$(( (i + 2) & 3 ))>>8&255]^__CRYPTO_T3[${a}$(( (i + 3) & 3 ))&255]^_ae_k[$((r * 4 + i))]"
    done
    t=$a a=$b b=$t
  done
  for ((i = 0; i < 4; i++)); do
    e+=",_ae_x$i=(__CRYPTO_SBOX[_ae_y$i>>24]<<24|__CRYPTO_SBOX[_ae_y$(( (i + 1) & 3 ))>>16&255]<<16"
    e+="|__CRYPTO_SBOX[_ae_y$(( (i + 2) & 3 ))>>8&255]<<8|__CRYPTO_SBOX[_ae_y$(( (i + 3) & 3 ))&255])^_ae_k[$((40 + i))]"
  done
  __CRYPTO_CIPHER_AES_ENC=$e,1     # ",1": status 0 whatever the last word is (set -e)
}

# ---------------------------------------------------------------------------
# Key expansion, as words
#
# KEY16 -> OUT_RK[44]   (big-endian 32-bit words; what __CRYPTO_CIPHER_AES_ENC reads as _ae_k)
# One command per round: w[i] = w[i-4] ^ SubWord(RotWord(w[i-1])) ^ rcon, then three plain xors.
# ---------------------------------------------------------------------------

__crypto_cipher_aes_expandw() {
  __crypto_cipher_aes_init

  local -n _kw_key=$1 _kw_rk=$2
  local -i _kw_i _kw_t
  local -a _kw_w=(
    "$(( _kw_key[0] << 24 | _kw_key[1] << 16 | _kw_key[2] << 8 | _kw_key[3] ))"
    "$(( _kw_key[4] << 24 | _kw_key[5] << 16 | _kw_key[6] << 8 | _kw_key[7] ))"
    "$(( _kw_key[8] << 24 | _kw_key[9] << 16 | _kw_key[10] << 8 | _kw_key[11] ))"
    "$(( _kw_key[12] << 24 | _kw_key[13] << 16 | _kw_key[14] << 8 | _kw_key[15] ))"
  )

  for ((_kw_i = 4; _kw_i < 44; _kw_i += 4)); do
    ((_kw_t = _kw_w[_kw_i-1],
      _kw_w[_kw_i] = _kw_w[_kw_i-4] ^ __CRYPTO_CIPHER_RCON[_kw_i>>2] << 24 ^
        (__CRYPTO_SBOX[_kw_t>>16&255] << 24 | __CRYPTO_SBOX[_kw_t>>8&255] << 16 |
         __CRYPTO_SBOX[_kw_t&255] << 8 | __CRYPTO_SBOX[_kw_t>>24]),
      _kw_w[_kw_i+1] = _kw_w[_kw_i-3] ^ _kw_w[_kw_i],
      _kw_w[_kw_i+2] = _kw_w[_kw_i-2] ^ _kw_w[_kw_i+1],
      _kw_w[_kw_i+3] = _kw_w[_kw_i-1] ^ _kw_w[_kw_i+2], 1))
  done

  _kw_rk=("${_kw_w[@]}")
}


# ---------------------------------------------------------------------------
# Key expansion
#
# KEY16 -> OUT_RK[176]
# ---------------------------------------------------------------------------

__crypto_cipher_aes_expand() {
  __crypto_cipher_aes_init

  local -n _ke_key=$1
  local -n _ke_rk=$2

  local -a w=("${_ke_key[@]}")

  local i j
  local rcon_idx=1
  local t0 t1 t2 t3 tmp

  for ((i=4; i<44; i++)); do
    j=$(((i-1)*4))

    t0=${w[j]}
    t1=${w[j+1]}
    t2=${w[j+2]}
    t3=${w[j+3]}

    if (( (i & 3) == 0 )); then
      tmp=$t0

      t0=$((__CRYPTO_SBOX[t1] ^ __CRYPTO_CIPHER_RCON[rcon_idx]))
      t1=${__CRYPTO_SBOX[t2]}
      t2=${__CRYPTO_SBOX[t3]}
      t3=${__CRYPTO_SBOX[tmp]}

      ((rcon_idx++))
    fi

    j=$(((i-4)*4))

    w[i*4]=$((w[j] ^ t0))
    w[i*4+1]=$((w[j+1] ^ t1))
    w[i*4+2]=$((w[j+2] ^ t2))
    w[i*4+3]=$((w[j+3] ^ t3))
  done

  _ke_rk=("${w[@]}")
}

# ---------------------------------------------------------------------------
# AES block encryption
#
# IN16 RK176 OUT16
#
# State layout: column-major, matching AES specification.
# ---------------------------------------------------------------------------


__crypto_cipher_aes_block() { # IN16 RK176 OUT16
  __crypto_cipher_aes_ttable_init

  local -n _ab_in=$1 _ab_rk=$2 _ab_out=$3

  local -a _ae_k=()
  local -i _ab_i _ab_j
  local -i _ae_x0 _ae_x1 _ae_x2 _ae_x3 _ae_y0 _ae_y1 _ae_y2 _ae_y3

  # Pack the round keys into 32-bit words (big-endian).
  for ((_ab_i = 0, _ab_j = 0; _ab_i < 44; _ab_i++, _ab_j += 4)); do
    _ae_k[_ab_i]=$(( _ab_rk[_ab_j] << 24 | _ab_rk[_ab_j+1] << 16 | _ab_rk[_ab_j+2] << 8 | _ab_rk[_ab_j+3] ))
  done

  # Load the input as four big-endian words, encrypt, unpack.
  ((_ae_x0 = _ab_in[0] << 24 | _ab_in[1] << 16 | _ab_in[2] << 8 | _ab_in[3],
    _ae_x1 = _ab_in[4] << 24 | _ab_in[5] << 16 | _ab_in[6] << 8 | _ab_in[7],
    _ae_x2 = _ab_in[8] << 24 | _ab_in[9] << 16 | _ab_in[10] << 8 | _ab_in[11],
    _ae_x3 = _ab_in[12] << 24 | _ab_in[13] << 16 | _ab_in[14] << 8 | _ab_in[15],
    __CRYPTO_CIPHER_AES_ENC))

  _ab_out=(
    "$((_ae_x0 >> 24))" "$((_ae_x0 >> 16 & 255))" "$((_ae_x0 >> 8 & 255))" "$((_ae_x0 & 255))"
    "$((_ae_x1 >> 24))" "$((_ae_x1 >> 16 & 255))" "$((_ae_x1 >> 8 & 255))" "$((_ae_x1 & 255))"
    "$((_ae_x2 >> 24))" "$((_ae_x2 >> 16 & 255))" "$((_ae_x2 >> 8 & 255))" "$((_ae_x2 & 255))"
    "$((_ae_x3 >> 24))" "$((_ae_x3 >> 16 & 255))" "$((_ae_x3 >> 8 & 255))" "$((_ae_x3 & 255))"
  )
}



__crypto_cipher_aes_block1() { # IN16 RK176 OUT16
  __crypto_cipher_aes_init

  local -n _ae_in=$1 _ae_rk=$2 _ae_out=$3

  # Scalar AES state
  local -i s0 s1 s2 s3
  local -i s4 s5 s6 s7
  local -i s8 s9 s10 s11
  local -i s12 s13 s14 s15

  local -i t1 t2 t3
  local -i a0 a1 a2 a3 tt
  local -i x0 x1 x2 x3
  local -i r b

  # Load state
  s0=${_ae_in[0]}
  s1=${_ae_in[1]}
  s2=${_ae_in[2]}
  s3=${_ae_in[3]}
  s4=${_ae_in[4]}
  s5=${_ae_in[5]}
  s6=${_ae_in[6]}
  s7=${_ae_in[7]}
  s8=${_ae_in[8]}
  s9=${_ae_in[9]}
  s10=${_ae_in[10]}
  s11=${_ae_in[11]}
  s12=${_ae_in[12]}
  s13=${_ae_in[13]}
  s14=${_ae_in[14]}
  s15=${_ae_in[15]}

  # Initial AddRoundKey
  s0=$((s0 ^ _ae_rk[0]))
  s1=$((s1 ^ _ae_rk[1]))
  s2=$((s2 ^ _ae_rk[2]))
  s3=$((s3 ^ _ae_rk[3]))
  s4=$((s4 ^ _ae_rk[4]))
  s5=$((s5 ^ _ae_rk[5]))
  s6=$((s6 ^ _ae_rk[6]))
  s7=$((s7 ^ _ae_rk[7]))
  s8=$((s8 ^ _ae_rk[8]))
  s9=$((s9 ^ _ae_rk[9]))
  s10=$((s10 ^ _ae_rk[10]))
  s11=$((s11 ^ _ae_rk[11]))
  s12=$((s12 ^ _ae_rk[12]))
  s13=$((s13 ^ _ae_rk[13]))
  s14=$((s14 ^ _ae_rk[14]))
  s15=$((s15 ^ _ae_rk[15]))

  # Rounds 1-9
  for ((r=1; r<=9; r++)); do

    # SubBytes
    s0=${__CRYPTO_SBOX[s0]}
    s1=${__CRYPTO_SBOX[s1]}
    s2=${__CRYPTO_SBOX[s2]}
    s3=${__CRYPTO_SBOX[s3]}
    s4=${__CRYPTO_SBOX[s4]}
    s5=${__CRYPTO_SBOX[s5]}
    s6=${__CRYPTO_SBOX[s6]}
    s7=${__CRYPTO_SBOX[s7]}
    s8=${__CRYPTO_SBOX[s8]}
    s9=${__CRYPTO_SBOX[s9]}
    s10=${__CRYPTO_SBOX[s10]}
    s11=${__CRYPTO_SBOX[s11]}
    s12=${__CRYPTO_SBOX[s12]}
    s13=${__CRYPTO_SBOX[s13]}
    s14=${__CRYPTO_SBOX[s14]}
    s15=${__CRYPTO_SBOX[s15]}

    # ShiftRows
    t1=$s1
    s1=$s5
    s5=$s9
    s9=$s13
    s13=$t1

    t1=$s2
    t2=$s6
    s2=$s10
    s6=$s14
    s10=$t1
    s14=$t2

    t1=$s3
    t2=$s7
    t3=$s11
    s3=$s15
    s7=$t1
    s11=$t2
    s15=$t3

    # MixColumns: column 0
    a0=$s0; a1=$s1; a2=$s2; a3=$s3
    tt=$((a0 ^ a1 ^ a2 ^ a3))
    x0=${__CRYPTO_XTIME[a0 ^ a1]}
    x1=${__CRYPTO_XTIME[a1 ^ a2]}
    x2=${__CRYPTO_XTIME[a2 ^ a3]}
    x3=${__CRYPTO_XTIME[a3 ^ a0]}
    s0=$((a0 ^ tt ^ x0))
    s1=$((a1 ^ tt ^ x1))
    s2=$((a2 ^ tt ^ x2))
    s3=$((a3 ^ tt ^ x3))

    # MixColumns: column 1
    a0=$s4; a1=$s5; a2=$s6; a3=$s7
    tt=$((a0 ^ a1 ^ a2 ^ a3))
    x0=${__CRYPTO_XTIME[a0 ^ a1]}
    x1=${__CRYPTO_XTIME[a1 ^ a2]}
    x2=${__CRYPTO_XTIME[a2 ^ a3]}
    x3=${__CRYPTO_XTIME[a3 ^ a0]}
    s4=$((a0 ^ tt ^ x0))
    s5=$((a1 ^ tt ^ x1))
    s6=$((a2 ^ tt ^ x2))
    s7=$((a3 ^ tt ^ x3))

    # MixColumns: column 2
    a0=$s8; a1=$s9; a2=$s10; a3=$s11
    tt=$((a0 ^ a1 ^ a2 ^ a3))
    x0=${__CRYPTO_XTIME[a0 ^ a1]}
    x1=${__CRYPTO_XTIME[a1 ^ a2]}
    x2=${__CRYPTO_XTIME[a2 ^ a3]}
    x3=${__CRYPTO_XTIME[a3 ^ a0]}
    s8=$((a0 ^ tt ^ x0))
    s9=$((a1 ^ tt ^ x1))
    s10=$((a2 ^ tt ^ x2))
    s11=$((a3 ^ tt ^ x3))

    # MixColumns: column 3
    a0=$s12; a1=$s13; a2=$s14; a3=$s15
    tt=$((a0 ^ a1 ^ a2 ^ a3))
    x0=${__CRYPTO_XTIME[a0 ^ a1]}
    x1=${__CRYPTO_XTIME[a1 ^ a2]}
    x2=${__CRYPTO_XTIME[a2 ^ a3]}
    x3=${__CRYPTO_XTIME[a3 ^ a0]}
    s12=$((a0 ^ tt ^ x0))
    s13=$((a1 ^ tt ^ x1))
    s14=$((a2 ^ tt ^ x2))
    s15=$((a3 ^ tt ^ x3))

    # AddRoundKey
    b=$((r << 4))

    s0=$((s0 ^ _ae_rk[b]))
    s1=$((s1 ^ _ae_rk[b+1]))
    s2=$((s2 ^ _ae_rk[b+2]))
    s3=$((s3 ^ _ae_rk[b+3]))
    s4=$((s4 ^ _ae_rk[b+4]))
    s5=$((s5 ^ _ae_rk[b+5]))
    s6=$((s6 ^ _ae_rk[b+6]))
    s7=$((s7 ^ _ae_rk[b+7]))
    s8=$((s8 ^ _ae_rk[b+8]))
    s9=$((s9 ^ _ae_rk[b+9]))
    s10=$((s10 ^ _ae_rk[b+10]))
    s11=$((s11 ^ _ae_rk[b+11]))
    s12=$((s12 ^ _ae_rk[b+12]))
    s13=$((s13 ^ _ae_rk[b+13]))
    s14=$((s14 ^ _ae_rk[b+14]))
    s15=$((s15 ^ _ae_rk[b+15]))
  done

  # Final round: SubBytes
  s0=${__CRYPTO_SBOX[s0]}
  s1=${__CRYPTO_SBOX[s1]}
  s2=${__CRYPTO_SBOX[s2]}
  s3=${__CRYPTO_SBOX[s3]}
  s4=${__CRYPTO_SBOX[s4]}
  s5=${__CRYPTO_SBOX[s5]}
  s6=${__CRYPTO_SBOX[s6]}
  s7=${__CRYPTO_SBOX[s7]}
  s8=${__CRYPTO_SBOX[s8]}
  s9=${__CRYPTO_SBOX[s9]}
  s10=${__CRYPTO_SBOX[s10]}
  s11=${__CRYPTO_SBOX[s11]}
  s12=${__CRYPTO_SBOX[s12]}
  s13=${__CRYPTO_SBOX[s13]}
  s14=${__CRYPTO_SBOX[s14]}
  s15=${__CRYPTO_SBOX[s15]}

  # Final ShiftRows
  t1=$s1
  s1=$s5
  s5=$s9
  s9=$s13
  s13=$t1

  t1=$s2
  t2=$s6
  s2=$s10
  s6=$s14
  s10=$t1
  s14=$t2

  t1=$s3
  t2=$s7
  t3=$s11
  s3=$s15
  s7=$t1
  s11=$t2
  s15=$t3

  # Final AddRoundKey
  s0=$((s0 ^ _ae_rk[160]))
  s1=$((s1 ^ _ae_rk[161]))
  s2=$((s2 ^ _ae_rk[162]))
  s3=$((s3 ^ _ae_rk[163]))
  s4=$((s4 ^ _ae_rk[164]))
  s5=$((s5 ^ _ae_rk[165]))
  s6=$((s6 ^ _ae_rk[166]))
  s7=$((s7 ^ _ae_rk[167]))
  s8=$((s8 ^ _ae_rk[168]))
  s9=$((s9 ^ _ae_rk[169]))
  s10=$((s10 ^ _ae_rk[170]))
  s11=$((s11 ^ _ae_rk[171]))
  s12=$((s12 ^ _ae_rk[172]))
  s13=$((s13 ^ _ae_rk[173]))
  s14=$((s14 ^ _ae_rk[174]))
  s15=$((s15 ^ _ae_rk[175]))

  # Store output
  _ae_out=(
    "$s0" "$s1" "$s2" "$s3"
    "$s4" "$s5" "$s6" "$s7"
    "$s8" "$s9" "$s10" "$s11"
    "$s12" "$s13" "$s14" "$s15"
  )
}











# ---------------------------------------------------------------------------
# AES-128 convenience interface
#
# crypto.cipher.aes KEY BLOCK OUT
#
# Expands the key and encrypts one block.
# ---------------------------------------------------------------------------

__crypto_cipher_aes() {
    data.array.isarray "$3" || return 2
  [[ $# -eq 3 ]] || return 2
  __crypto_cipher_aes_ttable_init

  local -n _a_blk=$2 _a_out=$3
  local -a _ae_k
  local -i _ae_x0 _ae_x1 _ae_x2 _ae_x3 _ae_y0 _ae_y1 _ae_y2 _ae_y3

  __crypto_cipher_aes_expandw "$1" _ae_k || return

  ((_ae_x0 = _a_blk[0] << 24 | _a_blk[1] << 16 | _a_blk[2] << 8 | _a_blk[3],
    _ae_x1 = _a_blk[4] << 24 | _a_blk[5] << 16 | _a_blk[6] << 8 | _a_blk[7],
    _ae_x2 = _a_blk[8] << 24 | _a_blk[9] << 16 | _a_blk[10] << 8 | _a_blk[11],
    _ae_x3 = _a_blk[12] << 24 | _a_blk[13] << 16 | _a_blk[14] << 8 | _a_blk[15],
    __CRYPTO_CIPHER_AES_ENC))

  _a_out=(
    "$((_ae_x0 >> 24))" "$((_ae_x0 >> 16 & 255))" "$((_ae_x0 >> 8 & 255))" "$((_ae_x0 & 255))"
    "$((_ae_x1 >> 24))" "$((_ae_x1 >> 16 & 255))" "$((_ae_x1 >> 8 & 255))" "$((_ae_x1 & 255))"
    "$((_ae_x2 >> 24))" "$((_ae_x2 >> 16 & 255))" "$((_ae_x2 >> 8 & 255))" "$((_ae_x2 & 255))"
    "$((_ae_x3 >> 24))" "$((_ae_x3 >> 16 & 255))" "$((_ae_x3 >> 8 & 255))" "$((_ae_x3 & 255))"
  )
}

# ---------------------------------------------------------------------------
# bash 3.2 to 4.2 have no namerefs: the key schedule and the one-block interface are defined again
# here, reading their byte arrays with data.bytes.valid (which also checks them) and writing results
# with eval.  crypto.aead.gcmseal calls __crypto_cipher_aes_expandw with the key's name, as above.
# ---------------------------------------------------------------------------
# (imported in a command of its own: an alias expands only in code read after it)
if shlibs.bashbefore 4 3; then
shlibs.import data.bytes.valid
fi
if shlibs.bashbefore 4 3; then

__crypto_cipher_aes_expandw() { # KEY OUT   44 big-endian round-key words; status 2 for a bad KEY
  __crypto_cipher_aes_init
  local _kw_k _kw_i _kw_t _kw_out_var=$2
  data.bytes.valid "$1" _kw_k || return 2
  set -- $_kw_k
  [ $# -eq 16 ] || return 2
  local -a _kw_w=(
    "$(( $1 << 24 | $2 << 16 | $3 << 8 | $4 ))"
    "$(( $5 << 24 | $6 << 16 | $7 << 8 | $8 ))"
    "$(( $9 << 24 | ${10} << 16 | ${11} << 8 | ${12} ))"
    "$(( ${13} << 24 | ${14} << 16 | ${15} << 8 | ${16} ))"
  )
  for ((_kw_i = 4; _kw_i < 44; _kw_i += 4)); do
    ((_kw_t = _kw_w[_kw_i-1],
      _kw_w[_kw_i] = _kw_w[_kw_i-4] ^ __CRYPTO_CIPHER_RCON[_kw_i>>2] << 24 ^
        (__CRYPTO_SBOX[_kw_t>>16&255] << 24 | __CRYPTO_SBOX[_kw_t>>8&255] << 16 |
         __CRYPTO_SBOX[_kw_t&255] << 8 | __CRYPTO_SBOX[_kw_t>>24]),
      _kw_w[_kw_i+1] = _kw_w[_kw_i-3] ^ _kw_w[_kw_i],
      _kw_w[_kw_i+2] = _kw_w[_kw_i-2] ^ _kw_w[_kw_i+1],
      _kw_w[_kw_i+3] = _kw_w[_kw_i-1] ^ _kw_w[_kw_i+2], 1))
  done
  eval "$_kw_out_var=(\"\${_kw_w[@]}\")"
}

__crypto_cipher_aes() {
    data.array.isarray "$3" || return 2
  [ $# -eq 3 ] || return 2
  __crypto_cipher_aes_ttable_init
  local __cca_b __cca_out=$3
  local -a _ae_k __cca_o
  local _ae_x0 _ae_x1 _ae_x2 _ae_x3 _ae_y0 _ae_y1 _ae_y2 _ae_y3
  data.bytes.valid "$2" __cca_b || return 2
  __crypto_cipher_aes_expandw "$1" _ae_k || return 2
  set -- $__cca_b
  [ $# -eq 16 ] || return 2
  ((_ae_x0 = $1 << 24 | $2 << 16 | $3 << 8 | $4,
    _ae_x1 = $5 << 24 | $6 << 16 | $7 << 8 | $8,
    _ae_x2 = $9 << 24 | ${10} << 16 | ${11} << 8 | ${12},
    _ae_x3 = ${13} << 24 | ${14} << 16 | ${15} << 8 | ${16},
    __CRYPTO_CIPHER_AES_ENC))
  __cca_o=(
    "$((_ae_x0 >> 24))" "$((_ae_x0 >> 16 & 255))" "$((_ae_x0 >> 8 & 255))" "$((_ae_x0 & 255))"
    "$((_ae_x1 >> 24))" "$((_ae_x1 >> 16 & 255))" "$((_ae_x1 >> 8 & 255))" "$((_ae_x1 & 255))"
    "$((_ae_x2 >> 24))" "$((_ae_x2 >> 16 & 255))" "$((_ae_x2 >> 8 & 255))" "$((_ae_x2 & 255))"
    "$((_ae_x3 >> 24))" "$((_ae_x3 >> 16 & 255))" "$((_ae_x3 >> 8 & 255))" "$((_ae_x3 & 255))"
  )
  eval "$__cca_out=(\"\${__cca_o[@]}\")"
}
fi
