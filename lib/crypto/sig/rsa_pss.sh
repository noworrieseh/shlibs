shlibs.import data.array.isarray data.array.global
shlibs.import data.array.local

# See rsa_pss.  sh (dash): byte arrays are data.array.* proxies throughout.
shlibs.import crypto.util crypto.sig._common crypto.sig.rsa_pkcs1 crypto.hash.sha256.bytes \
  data.array.clear data.array.concat data.array.copy data.array.fill data.array.get \
  data.array.length data.array.slice data.bytes.eq

# crypto.sig.rsa_pss N E SIGNATURE DIGEST   check the RSASSA-PSS signature SIGNATURE (RFC 8017, 8.1.2)
# of the message whose SHA-256 hash is DIGEST (32 bytes), made with the RSA public key (N, E): the
# modulus and the public exponent, big-endian (leading zero bytes are ignored).  The profile is the one
# X.509 and TLS 1.3 (rsa_pss_rsae_sha256) use: MGF1 with SHA-256 and a 32-byte salt.  Status 0 valid;
# 1 invalid (a wrong signature or encoding, a signature not below N, a modulus of fewer than 512 or
# more than 16384 bits, an even one); 2 for not four arguments, a bad name, an empty N or E, or a
# DIGEST that is not 32 bytes.  All arguments are names of byte arrays.

__crypto_sig_sha256() { crypto.hash.sha256.bytes "$1" "$2"; }

# __crypto_sig_mgf1_sha256 SEED LENGTH OUT
__crypto_sig_mgf1_sha256() {
  data.array.local __mg_msg __mg_digest __mg_part
  local __mg_seed=$1 __mg_needed=$2 __mg_out=$3 __mg_counter=0 __mg_take __mg_n
  data.array.isarray "$__mg_out" || data.array.global "$__mg_out"   # an internal output: made here if new
  data.array.clear "$__mg_out" || return 2
  while :; do
    data.array.length "$__mg_out" __mg_n || return 2
    [ "$__mg_n" -lt "$__mg_needed" ] || break
    data.array.clear __mg_msg || return 2
    data.array.concat __mg_msg "$__mg_seed" || return 2
    data.array.append __mg_msg $(((__mg_counter >> 24) & 255)) $(((__mg_counter >> 16) & 255)) \
      $(((__mg_counter >> 8) & 255)) $((__mg_counter & 255)) || return 2
    __crypto_sig_sha256 __mg_msg __mg_digest || return 1
    data.array.length __mg_digest __mg_take || return 2
    if [ $((__mg_n + __mg_take)) -gt "$__mg_needed" ]; then __mg_take=$((__mg_needed - __mg_n)); fi
    [ "$__mg_take" -gt 0 ] || return 1
    data.array.slice __mg_digest 0 "$__mg_take" __mg_part || return 2
    data.array.concat "$__mg_out" __mg_part || return 2
    __mg_counter=$((__mg_counter + 1))
  done
}

__crypto_sig_rsa_pss() { # N E SIGNATURE DIGEST
  data.array.local __ps_n __ps_em __ps_h __ps_masked __ps_db __ps_mask __ps_salt __ps_mp __ps_check
  [ $# -eq 4 ] || return 2
  shlibs.isvarname "$1" "$2" "$3" "$4" || return 2
  local __ps_nb=$1 __ps_e=$2 __ps_sig=$3 __ps_mhash=$4
  local __ps_hlen __ps_nn __ps_en __ps_limbs __ps_top __ps_nbits=0 __ps_embits __ps_emlen __ps_dblen
  local __ps_unused __ps_i __ps_v __ps_saltlen __ps_j
  data.array.length "$__ps_mhash" __ps_hlen || return 2
  data.array.length "$__ps_nb" __ps_nn || return 2
  data.array.length "$__ps_e" __ps_en || return 2
  [ "$__ps_hlen" -eq 32 ] && [ "$__ps_nn" -gt 0 ] && [ "$__ps_en" -gt 0 ] || return 2
  __crypto_sig_rsa_key "$__ps_nb" __ps_n || return 1
  data.array.length __ps_n __ps_limbs || return 2
  eval "__ps_top=\${__ps_n__a_$((__ps_limbs - 1)):-0}"
  while [ "$__ps_top" -ne 0 ]; do __ps_nbits=$((__ps_nbits + 1)); __ps_top=$((__ps_top >> 1)); done
  __ps_embits=$(( (__ps_limbs - 1) * 26 + __ps_nbits - 1 ))
  __crypto_sig_rsa_public_op __ps_n "$__ps_e" "$__ps_sig" __ps_em || return 1
  # EM = maskedDB || H || BC; DB = PS (zeros) || 01 || salt; salt of 32 bytes
  data.array.length __ps_em __ps_emlen || return 2
  __ps_dblen=$((__ps_emlen - 32 - 1))
  [ "$__ps_dblen" -ge 33 ] || return 1
  data.array.get __ps_em "$((__ps_emlen - 1))" __ps_v || return 2
  [ "$__ps_v" -eq 188 ] || return 1
  data.array.slice __ps_em "$__ps_dblen" 32 __ps_h || return 2
  data.array.slice __ps_em 0 "$__ps_dblen" __ps_masked || return 2
  __crypto_sig_mgf1_sha256 __ps_h "$__ps_dblen" __ps_mask || return 1
  data.array.clear __ps_db
  __ps_i=0
  while [ "$__ps_i" -lt "$__ps_dblen" ]; do
    data.array.get __ps_masked "$__ps_i" __ps_v || return 2
    data.array.get __ps_mask "$__ps_i" __ps_j || return 2
    data.array.append __ps_db $((__ps_v ^ __ps_j)) || return 2
    __ps_i=$((__ps_i + 1))
  done
  __ps_unused=$((8 * __ps_emlen - __ps_embits))
  if [ "$__ps_unused" -ne 0 ]; then
    data.array.get __ps_db 0 __ps_v || return 2
    data.array.set __ps_db 0 $((__ps_v & (255 >> __ps_unused))) || return 2
    data.array.get __ps_masked 0 __ps_v || return 2
    [ $((__ps_v >> (8 - __ps_unused))) -eq 0 ] || return 1
  fi
  __ps_i=0
  while [ "$__ps_i" -lt $((__ps_dblen - 33)) ]; do
    data.array.get __ps_db "$__ps_i" __ps_v || return 2
    [ "$__ps_v" -eq 0 ] || break
    __ps_i=$((__ps_i + 1))
  done
  [ "$__ps_i" -eq $((__ps_dblen - 33)) ] || return 1
  data.array.get __ps_db "$__ps_i" __ps_v || return 2
  [ "$__ps_v" -eq 1 ] || return 1
  data.array.slice __ps_db $((__ps_i + 1)) '' __ps_salt || return 2
  data.array.length __ps_salt __ps_saltlen || return 2
  [ "$__ps_saltlen" -eq 32 ] || return 1
  data.array.fill __ps_mp 0 0 0 0 0 0 0 0 || return 2
  data.array.concat __ps_mp "$__ps_mhash" || return 2
  data.array.concat __ps_mp __ps_salt || return 2
  __crypto_sig_sha256 __ps_mp __ps_check || return 1
  data.bytes.eq __ps_h __ps_check
}
