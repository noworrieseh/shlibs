
# See sha384 for the contract.  bash 4.3+: pure-bash code from bashcurl's bash_crypto.sh (no external
# tools); byte arrays are passed by name (namerefs).
# Written for bash 4.3+: an older bash runs the portable default instead.
if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/crypto/sha384"; return; fi

shlibs.import crypto.util

# ---------------------------------------------------------------------------
# SHA-384 (SHA-512 compression with the SHA-384 IV and 384-bit output)
# ---------------------------------------------------------------------------

__CRYPTO_SHA384_K=(
  428a2f98d728ae22 7137449123ef65cd b5c0fbcfec4d3b2f e9b5dba58189dbbc
  3956c25bf348b538 59f111f1b605d019 923f82a4af194f9b ab1c5ed5da6d8118
  d807aa98a3030242 12835b0145706fbe 243185be4ee4b28c 550c7dc3d5ffb4e2
  72be5d74f27b896f 80deb1fe3b1696b1 9bdc06a725c71235 c19bf174cf692694
  e49b69c19ef14ad2 efbe4786384f25e3 0fc19dc68b8cd5b5 240ca1cc77ac9c65
  2de92c6f592b0275 4a7484aa6ea6e483 5cb0a9dcbd41fbd4 76f988da831153b5
  983e5152ee66dfab a831c66d2db43210 b00327c898fb213f bf597fc7beef0ee4
  c6e00bf33da88fc2 d5a79147930aa725 06ca6351e003826f 142929670a0e6e70
  27b70a8546d22ffc 2e1b21385c26c926 4d2c6dfc5ac42aed 53380d139d95b3df
  650a73548baf63de 766a0abb3c77b2a8 81c2c92e47edaee6 92722c851482353b
  a2bfe8a14cf10364 a81a664bbc423001 c24b8b70d0f89791 c76c51a30654be30
  d192e819d6ef5218 d69906245565a910 f40e35855771202a 106aa07032bbd1b8
  19a4c116b8d2d0c8 1e376c085141ab53 2748774cdf8eeb99 34b0bcb5e19b48a8
  391c0cb3c5c95a63 4ed8aa4ae3418acb 5b9cca4f7763e373 682e6ff3d6b2b8a3
  748f82ee5defb2fc 78a5636f43172f60 84c87814a1f0ab72 8cc702081a6439ec
  90befffa23631e28 a4506cebde82bde9 bef9a3f7b2c67915 c67178f2e372532b
  ca273eceea26619c d186b8c721c0c207 eada7dd6cde0eb1e f57d4f7fee6ed178
  06f067aa72176fba 0a637dc5a2c898a6 113f9804bef90dae 1b710b35131c471b
  28db77f523047d84 32caab7b40c72493 3c9ebe0a15c9bebc 431d67c49c100d4c
  4cc5d4becb3e42b6 597f299cfc657e2a 5fcb6fab3ad6faec 6c44198c4a475817
)

__crypto_sha384_rotr() { # HI LO ROTATION OUT_HI OUT_LO
  local hi=$1 lo=$2 n=$3
  local -n _s384_rh=$4 _s384_rl=$5
  if (( n < 32 )); then
    _s384_rh=$(( ((hi >> n) | (lo << (32-n))) & 0xffffffff ))
    _s384_rl=$(( ((lo >> n) | (hi << (32-n))) & 0xffffffff ))
  elif (( n == 32 )); then
    _s384_rh=$lo; _s384_rl=$hi
  else
    n=$((n-32))
    _s384_rh=$(( ((lo >> n) | (hi << (32-n))) & 0xffffffff ))
    _s384_rl=$(( ((hi >> n) | (lo << (32-n))) & 0xffffffff ))
  fi
}

__crypto_sha384_add() { # OUT_HI OUT_LO HI LO [HI LO ...]
  local -n _s384_ah=$1 _s384_al=$2
  shift 2
  local low=0 high=0 hn ln
  while (($#)); do
    hn=$1; ln=$2; shift 2
    low=$((low + ${!ln}))
    high=$((high + ${!hn}))
  done
  _s384_al=$((low & 0xffffffff))
  _s384_ah=$(( (high + (low >> 32)) & 0xffffffff ))
}

__crypto_sha384() { # IN OUT
  [[ $# -eq 2 ]] || return 2
  local -n _s384_in=$1 _s384_out=$2
  local mask=0xffffffff bitlen_hi=0 bitlen_lo i off j idx
  local a_hi a_lo b_hi b_lo c_hi c_lo d_hi d_lo e_hi e_lo f_hi f_lo g_hi g_lo h_hi0 h_lo0 k_hi k_lo
  local s0_hi s0_lo s1_hi s1_lo t1_hi t1_lo t2_hi t2_lo ch_hi ch_lo maj_hi maj_lo
  local q1_hi q1_lo q2_hi q2_lo q3_hi q3_lo q4_hi q4_lo q5_hi q5_lo
  local -a msg=("${_s384_in[@]}") w_hi=() w_lo=() h_hi=() h_lo=()
  bitlen_lo=$(( ${#msg[@]} * 8 ))
  bitlen_hi=$(( bitlen_lo >> 32 )); bitlen_lo=$((bitlen_lo & mask))
  msg+=(128)
  while (( ${#msg[@]} % 128 != 112 )); do msg+=(0); done
  for ((i=0;i<8;i++)); do msg+=(0); done
  msg+=("$((bitlen_hi >> 24 & 255))" "$((bitlen_hi >> 16 & 255))" "$((bitlen_hi >> 8 & 255))" "$((bitlen_hi & 255))")
  msg+=("$((bitlen_lo >> 24 & 255))" "$((bitlen_lo >> 16 & 255))" "$((bitlen_lo >> 8 & 255))" "$((bitlen_lo & 255))")

  h_hi=(0xcbbb9d5d 0x629a292a 0x9159015a 0x152fecd8 0x67332667 0x8eb44a87 0xdb0c2e0d 0x47b5481d)
  h_lo=(0xc1059ed8 0x367cd507 0x3070dd17 0xf70e5939 0xffc00b31 0x68581511 0x64f98fa7 0xbefa4fa4)
  off=0
  while (( off < ${#msg[@]} )); do
    for ((i=0;i<16;i++)); do
      j=$((off+i*8))
      w_hi[i]=$(( (msg[j]<<24) | (msg[j+1]<<16) | (msg[j+2]<<8) | msg[j+3] ))
      w_lo[i]=$(( (msg[j+4]<<24) | (msg[j+5]<<16) | (msg[j+6]<<8) | msg[j+7] ))
    done
    for ((i=16;i<80;i++)); do
      idx=$((i-15)); __crypto_sha384_rotr "${w_hi[idx]}" "${w_lo[idx]}" 1 q1_hi q1_lo
      __crypto_sha384_rotr "${w_hi[idx]}" "${w_lo[idx]}" 8 q2_hi q2_lo
      q3_hi=$((w_hi[idx] >> 7)); q3_lo=$(((w_lo[idx] >> 7) | (w_hi[idx] << 25) & mask))
      s0_hi=$((q1_hi ^ q2_hi ^ q3_hi)); s0_lo=$((q1_lo ^ q2_lo ^ q3_lo))
      idx=$((i-2)); __crypto_sha384_rotr "${w_hi[idx]}" "${w_lo[idx]}" 19 q1_hi q1_lo
      __crypto_sha384_rotr "${w_hi[idx]}" "${w_lo[idx]}" 61 q2_hi q2_lo
      q3_hi=$((w_hi[idx] >> 6)); q3_lo=$(((w_lo[idx] >> 6) | (w_hi[idx] << 26) & mask))
      s1_hi=$((q1_hi ^ q2_hi ^ q3_hi)); s1_lo=$((q1_lo ^ q2_lo ^ q3_lo))
      idx=$((i-16)); j=$((i-7))
      __crypto_sha384_add q4_hi q4_lo "w_hi[idx]" "w_lo[idx]" "w_hi[j]" "w_lo[j]" s0_hi s0_lo s1_hi s1_lo
      w_hi[i]=$q4_hi; w_lo[i]=$q4_lo
    done
    a_hi=${h_hi[0]}; a_lo=${h_lo[0]}; b_hi=${h_hi[1]}; b_lo=${h_lo[1]}; c_hi=${h_hi[2]}; c_lo=${h_lo[2]}; d_hi=${h_hi[3]}; d_lo=${h_lo[3]}
    e_hi=${h_hi[4]}; e_lo=${h_lo[4]}; f_hi=${h_hi[5]}; f_lo=${h_lo[5]}; g_hi=${h_hi[6]}; g_lo=${h_lo[6]}; h_hi0=${h_hi[7]}; h_lo0=${h_lo[7]}
    for ((i=0;i<80;i++)); do
      __crypto_sha384_rotr "$e_hi" "$e_lo" 14 q1_hi q1_lo; __crypto_sha384_rotr "$e_hi" "$e_lo" 18 q2_hi q2_lo; __crypto_sha384_rotr "$e_hi" "$e_lo" 41 q3_hi q3_lo
      s1_hi=$((q1_hi ^ q2_hi ^ q3_hi)); s1_lo=$((q1_lo ^ q2_lo ^ q3_lo))
      ch_hi=$(((e_hi & f_hi) ^ ((~e_hi & mask) & g_hi))); ch_lo=$(((e_lo & f_lo) ^ ((~e_lo & mask) & g_lo)))
      printf -v k_hi '%d' "$((16#${__CRYPTO_SHA384_K[i]:0:8}))"; printf -v k_lo '%d' "$((16#${__CRYPTO_SHA384_K[i]:8:8}))"
      __crypto_sha384_add t1_hi t1_lo h_hi0 h_lo0 s1_hi s1_lo ch_hi ch_lo k_hi k_lo "w_hi[i]" "w_lo[i]"
      __crypto_sha384_rotr "$a_hi" "$a_lo" 28 q1_hi q1_lo; __crypto_sha384_rotr "$a_hi" "$a_lo" 34 q2_hi q2_lo; __crypto_sha384_rotr "$a_hi" "$a_lo" 39 q3_hi q3_lo
      s0_hi=$((q1_hi ^ q2_hi ^ q3_hi)); s0_lo=$((q1_lo ^ q2_lo ^ q3_lo))
      maj_hi=$(((a_hi & b_hi) ^ (a_hi & c_hi) ^ (b_hi & c_hi))); maj_lo=$(((a_lo & b_lo) ^ (a_lo & c_lo) ^ (b_lo & c_lo)))
      __crypto_sha384_add t2_hi t2_lo s0_hi s0_lo maj_hi maj_lo
      __crypto_sha384_add q4_hi q4_lo d_hi d_lo t1_hi t1_lo
      h_hi0=$g_hi; h_lo0=$g_lo; g_hi=$f_hi; g_lo=$f_lo; f_hi=$e_hi; f_lo=$e_lo
      e_hi=$q4_hi; e_lo=$q4_lo; d_hi=$c_hi; d_lo=$c_lo; c_hi=$b_hi; c_lo=$b_lo; b_hi=$a_hi; b_lo=$a_lo
      __crypto_sha384_add q5_hi q5_lo t1_hi t1_lo t2_hi t2_lo
      a_hi=$q5_hi; a_lo=$q5_lo
    done
    local -a round_hi=("$a_hi" "$b_hi" "$c_hi" "$d_hi" "$e_hi" "$f_hi" "$g_hi" "$h_hi0")
    local -a round_lo=("$a_lo" "$b_lo" "$c_lo" "$d_lo" "$e_lo" "$f_lo" "$g_lo" "$h_lo0")
    for ((i=0;i<8;i++)); do
      __crypto_sha384_add q1_hi q1_lo "h_hi[i]" "h_lo[i]" "round_hi[i]" "round_lo[i]"
      h_hi[i]=$q1_hi; h_lo[i]=$q1_lo
    done
    off=$((off+128))
  done
  _s384_out=()
  for ((i=0;i<6;i++)); do
    _s384_out+=("$((h_hi[i]>>24&255))" "$((h_hi[i]>>16&255))" "$((h_hi[i]>>8&255))" "$((h_hi[i]&255))")
    _s384_out+=("$((h_lo[i]>>24&255))" "$((h_lo[i]>>16&255))" "$((h_lo[i]>>8&255))" "$((h_lo[i]&255))")
  done
}
