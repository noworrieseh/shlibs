
# See sha256 for the contract.  bash 4.3+: pure-bash code from bashcurl's bash_crypto.sh (no external
# tools); byte arrays are passed by name (namerefs).
# Written for bash 4.3+: an older bash runs the portable default instead.
if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/crypto/sha256"; return; fi

shlibs.import crypto.util

# ---------------------------------------------------------------------------
# SHA-256
# ---------------------------------------------------------------------------

__CRYPTO_SHA256_K=(
  0x428a2f98 0x71374491 0xb5c0fbcf 0xe9b5dba5 0x3956c25b 0x59f111f1 0x923f82a4 0xab1c5ed5
  0xd807aa98 0x12835b01 0x243185be 0x550c7dc3 0x72be5d74 0x80deb1fe 0x9bdc06a7 0xc19bf174
  0xe49b69c1 0xefbe4786 0x0fc19dc6 0x240ca1cc 0x2de92c6f 0x4a7484aa 0x5cb0a9dc 0x76f988da
  0x983e5152 0xa831c66d 0xb00327c8 0xbf597fc7 0xc6e00bf3 0xd5a79147 0x06ca6351 0x14292967
  0x27b70a85 0x2e1b2138 0x4d2c6dfc 0x53380d13 0x650a7354 0x766a0abb 0x81c2c92e 0x92722c85
  0xa2bfe8a1 0xa81a664b 0xc24b8b70 0xc76c51a3 0xd192e819 0xd6990624 0xf40e3585 0x106aa070
  0x19a4c116 0x1e376c08 0x2748774c 0x34b0bcb5 0x391c0cb3 0x4ed8aa4a 0x5b9cca4f 0x682e6ff3
  0x748f82ee 0x78a5636f 0x84c87814 0x8cc70208 0x90befffa 0xa4506ceb 0xbef9a3f7 0xc67178f2
)

__crypto_sha256() { # IN OUT
  [[ $# -eq 2 ]] || return 2
  local -n _s_in=$1 _s_out=$2
  local mask=0xffffffff
  local -a msg=("${_s_in[@]}")
  local bitlen=$(( ${#msg[@]} * 8 ))
  msg+=("$((0x80))")
  while (( (${#msg[@]} % 64) != 56 )); do msg+=(0); done
  local hi=$(( (bitlen >> 32) & mask )) lo=$(( bitlen & mask ))
  msg+=("$(( (hi >> 24) & 255 ))" "$(( (hi >> 16) & 255 ))" "$(( (hi >> 8) & 255 ))" "$(( hi & 255 ))")
  msg+=("$(( (lo >> 24) & 255 ))" "$(( (lo >> 16) & 255 ))" "$(( (lo >> 8) & 255 ))" "$(( lo & 255 ))")

  local h0=0x6a09e667 h1=0xbb67ae85 h2=0x3c6ef372 h3=0xa54ff53a
  local h4=0x510e527f h5=0x9b05688c h6=0x1f83d9ab h7=0x5be0cd19
  local -a w=()
  local i
  for ((i = 0; i < 64; i++)); do w+=(0); done

  local off=0 total=${#msg[@]}
  local a b c d e f g h s0 s1 ch maj t1 t2 x y j
  while (( off < total )); do
    for ((i = 0; i < 16; i++)); do
      j=$((off + i * 4))
      w[i]=$(( (msg[j] << 24) | (msg[j+1] << 16) | (msg[j+2] << 8) | msg[j+3] ))
    done
    for ((i = 16; i < 64; i++)); do
      x=${w[i-15]} y=${w[i-2]}
      s0=$(( ((x >> 7) | (x << 25)) ^ ((x >> 18) | (x << 14)) ^ (x >> 3) )) ; s0=$((s0 & mask))
      s1=$(( ((y >> 17) | (y << 15)) ^ ((y >> 19) | (y << 13)) ^ (y >> 10) )) ; s1=$((s1 & mask))
      w[i]=$(( (w[i-16] + s0 + w[i-7] + s1) & mask ))
    done

    a=$h0; b=$h1; c=$h2; d=$h3; e=$h4; f=$h5; g=$h6; h=$h7
    for ((i = 0; i < 64; i++)); do
      s1=$(( ((e >> 6) | (e << 26)) ^ ((e >> 11) | (e << 21)) ^ ((e >> 25) | (e << 7)) )) ; s1=$((s1 & mask))
      ch=$(( (e & f) ^ ((~e & mask) & g) ))
      t1=$(( (h + s1 + ch + __CRYPTO_SHA256_K[i] + w[i]) & mask ))
      s0=$(( ((a >> 2) | (a << 30)) ^ ((a >> 13) | (a << 19)) ^ ((a >> 22) | (a << 10)) )) ; s0=$((s0 & mask))
      maj=$(( (a & b) ^ (a & c) ^ (b & c) ))
      t2=$(( (s0 + maj) & mask ))
      h=$g; g=$f; f=$e; e=$(( (d + t1) & mask ))
      d=$c; c=$b; b=$a; a=$(( (t1 + t2) & mask ))
    done
    h0=$(( (h0 + a) & mask )); h1=$(( (h1 + b) & mask ))
    h2=$(( (h2 + c) & mask )); h3=$(( (h3 + d) & mask ))
    h4=$(( (h4 + e) & mask )); h5=$(( (h5 + f) & mask ))
    h6=$(( (h6 + g) & mask )); h7=$(( (h7 + h) & mask ))
    off=$((off + 64))
  done

  _s_out=()
  local v
  for v in "$h0" "$h1" "$h2" "$h3" "$h4" "$h5" "$h6" "$h7"; do
    _s_out+=("$(( (v >> 24) & 255 ))" "$(( (v >> 16) & 255 ))" "$(( (v >> 8) & 255 ))" "$(( v & 255 ))")
  done
}

__crypto_sha256hex() { # HEX [OUT]
  local -a _sin _sout
  __crypto_hex2b "$1" _sin
  __crypto_sha256 _sin _sout
  if [[ -n ${2:-} ]]; then
    __crypto_b2hex _sout "$2"
  else
    __crypto_b2hex _sout
  fi
}
