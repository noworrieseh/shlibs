# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See session.  bash (3.2 and later): one TLS 1.3 connection kept open between calls, from bashcurl's
# tls_bash.sh (TLS_AES_128_GCM_SHA256, X25519; no ALPN, resumption or client certificates).
# net.tls.open does the handshake; net.tls.exchange sends a request and reads one HTTP response, so the
# connection can carry the next; net.tls.verify checks the certificate chain and CertificateVerify,
# which take longer than servers wait, so they run after the handshake (and can run in a
# background subshell while requests go on); net.tls.close.  net.tls.fetch (deprecated, lib/deprecated/net/tls/fetch) was one request on top of them.
# TLS_DEBUG=1 prints timings to stderr.  Written for bash 3.2 and later: no namerefs (an array argument
# is a name, read and written with eval) and no case-conversion expansions.  Before bash 4.3 the crypto
# it calls is lib/crypto's portable defaults, slower than its .bash files.

shlibs.import data.bytes.fromhex data.bytes.fromstr data.bytes.random data.bytes.read data.bytes.write data.bytes.eq_fast data.array.repeat data.array.local data.array.concat crypto.hash.sha256.bytes crypto.hash.hmac.bytes crypto.hash.hkdf crypto.aead.gcmseal crypto.aead.gcmopen crypto.kx.x25519
shlibs.import crypto.x509.verify_chain crypto.x509.parse crypto.sig.ecdsa crypto.sig.rsa_pkcs1 crypto.sig.rsa_pss crypto.hash.sha384.bytes
shlibs.import data.map.local data.map.get data.bytes.tohex net.tcp.open net.tcp.close net.tcp.recv str.lower
shlibs.import io.fd.open io.fd.read io.fd.close io.each
shlibs.import net.tls._proxyconnect shell.retvar

# __net_tls_sendbytes FD ARRAY   write a byte array to the descriptor.  A close_notify (or a final request) can
# land after the peer has closed its socket: the write ignores SIGPIPE, as session.dash's does, so that does not
# end the caller's shell (silently: under load the server's close came first and killed the test).
__net_tls_sendbytes() { ( trap '' PIPE; data.bytes.write "$2" ) >&"$1" 2>/dev/null; }

# The session: one connection at a time.  Set up only when this file is first sourced: sourcing it
# again (an import that does not know the module is loaded) must not forget an open connection.
if [ -z "${__TLS_S_OPEN+x}" ]; then
__TLS_S_OPEN=0 __TLS_S_FD= __TLS_S_CSEQ=0 __TLS_S_SSEQ=0 __TLS_S_EOF=0
__TLS_S_SNI= __TLS_S_CA= __TLS_S_INSECURE=0 __TLS_S_CVSCHEME=0 __TLS_S_VERIFIED=0
__TLS_S_CKEY=() __TLS_S_CIV=() __TLS_S_SKEY=() __TLS_S_SIV=()
__TLS_S_CERT=() __TLS_S_CVSIG=() __TLS_S_CVTRANS=() __TLS_S_BUF=()
TLS_REUSABLE=0 TLS_GOT=0
fi

TLS_VERSION=1.0


# Globals used while building/parsing.
__TLS_W=()
__TLS_TRANSCRIPT=()
__TLS_HS_BUF=()

__net_tls_w_reset() { __TLS_W=(); }
__net_tls_w_u8() { __TLS_W+=("$(( $1 & 255 ))"); }
__net_tls_w_u16() { __TLS_W+=("$(( ($1 >> 8) & 255 ))" "$(( $1 & 255 ))"); }
__net_tls_w_u24() { __TLS_W+=("$(( ($1 >> 16) & 255 ))" "$(( ($1 >> 8) & 255 ))" "$(( $1 & 255 ))"); }
__net_tls_w_arr() {
  data.array.concat __TLS_W "$1" || return 2
}
__net_tls_w_ascii() {
  local s=$1 i cp
  for ((i = 0; i < ${#s}; i++)); do
    printf -v cp '%d' "'${s:i:1}"
    __TLS_W+=("$cp")
  done
}

# Encrypt a TLSInnerPlaintext (content + type) into an application_data record.
__net_tls_record_encrypt() { # KEY IV SEQ CONTENT INNER_TYPE OUT_RECORD
  local _ra_seq=$3 _ra_inner=$5 _ra_i _ra_clen
  data.array.local _ra_nonce _ra_pt _ra_ct _ra_tag _ra_hdr
  eval "_ra_nonce=(\"\${$2[@]}\"); _ra_pt=(\"\${$4[@]}\" \"\$_ra_inner\")"
  for ((_ra_i = 0; _ra_i < 8; _ra_i++)); do
    _ra_nonce[4+_ra_i]=$(( _ra_nonce[4+_ra_i] ^ ((_ra_seq >> (8 * (7 - _ra_i))) & 255) ))
  done
  # the AAD is the record header, whose length field is the ciphertext's: GCM's output is as long
  # as its input, plus the 16-byte tag, so the header is known before encrypting (once)
  _ra_clen=$(( ${#_ra_pt[@]} + 16 ))
  _ra_hdr=(23 3 3 $(( (_ra_clen >> 8) & 255 )) $(( _ra_clen & 255 )))
  __crypto_aead_gcm_crypt "$1" _ra_nonce _ra_hdr _ra_pt _ra_ct _ra_tag
  eval "$6=(\"\${_ra_hdr[@]}\" \"\${_ra_ct[@]}\" \"\${_ra_tag[@]}\")"
}

# Decrypt an application_data record payload (after the 5-byte header).
__net_tls_record_decrypt() { # KEY IV SEQ HEADER CT TAG OUT_CONTENT OUT_TYPE OK
  local _rd_seq=$3 _rd_i _rd_ok=0 _rd_idx
  data.array.local _rd_nonce _rd_pt
  eval "_rd_nonce=(\"\${$2[@]}\")"
  for ((_rd_i = 0; _rd_i < 8; _rd_i++)); do
    _rd_nonce[4+_rd_i]=$(( _rd_nonce[4+_rd_i] ^ ((_rd_seq >> (8 * (7 - _rd_i))) & 255) ))
  done
  __crypto_aead_gcm_decrypt "$1" _rd_nonce "$4" "$5" "$6" _rd_pt _rd_ok
  eval "$9=\$_rd_ok"
  if (( _rd_ok == 0 )); then
    eval "$7=(); $8=-1"; return 1
  fi
  # strip trailing zero padding; last non-zero byte is the content type
  _rd_idx=$(( ${#_rd_pt[@]} - 1 ))
  while (( _rd_idx >= 0 )) && (( _rd_pt[_rd_idx] == 0 )); do _rd_idx=$((_rd_idx - 1)); done
  if (( _rd_idx < 0 )); then eval "$7=(); $8=-1"; return 1; fi
  eval "$8=\${_rd_pt[_rd_idx]}; $7=(\"\${_rd_pt[@]:0:_rd_idx}\")"
  return 0
}

# Read one TLS record from FD. Sets __TLS_REC_TYPE, __TLS_REC_HDR, __TLS_REC_PAYLOAD.
__net_tls_read_record() { # FD
  local fd=$1
  data.array.local hdr
  net.tcp.recv "$fd" 5 hdr || return 1
  __TLS_REC_TYPE=${hdr[0]}
  __TLS_REC_HDR=("${hdr[@]}")
  local len=$(( (hdr[3] << 8) | hdr[4] ))
  __TLS_REC_PAYLOAD=()
  (( len > 0 )) && { net.tcp.recv "$fd" "$len" __TLS_REC_PAYLOAD || return 1; }
  return 0
}

# Parse an X25519 key_share extension from a ServerHello extensions blob.
__net_tls_parse_server_hello() { # BODY
  data.array.local _sh
  eval "_sh=(\"\${$1[@]}\")"
  # body: legacy_version(2) random(32) sid_len(1) sid sid...
  # We parse from fixed offsets.
  local pos=0
  pos=$((pos + 2 + 32))
  local sid_len=${_sh[pos]}; pos=$((pos + 1 + sid_len))
  local cipher=$(( (_sh[pos] << 8) | _sh[pos+1] )); pos=$((pos + 2))
  local comp=${_sh[pos]}; pos=$((pos + 1))
  if (( cipher != 0x1301 )); then
    local cipher_hex
    printf -v cipher_hex '%04x' "$cipher"
    TLS_ERROR="server selected unsupported cipher 0x$cipher_hex"
    return 1
  fi
  # extensions
  local ext_total=$(( (_sh[pos] << 8) | _sh[pos+1] )); pos=$((pos + 2))
  local ext_end=$((pos + ext_total))
  __TLS_SERVER_PUB=()
  while (( pos + 4 <= ext_end )); do
    local etype=$(( (_sh[pos] << 8) | _sh[pos+1] ))
    local elen=$(( (_sh[pos+2] << 8) | _sh[pos+3] ))
    pos=$((pos + 4))
    if (( etype == 0x0033 )); then # key_share
      local group=$(( (_sh[pos] << 8) | _sh[pos+1] ))
      local klen=$(( (_sh[pos+2] << 8) | _sh[pos+3] ))
      if (( group != 0x001d )); then
        local group_hex
        printf -v group_hex '%04x' "$group"
        TLS_ERROR="server selected unsupported group 0x$group_hex"
        return 1
      fi
      __TLS_SERVER_PUB=("${_sh[@]:pos+4:klen}")
    fi
    pos=$((pos + elen))
  done
  if (( ${#__TLS_SERVER_PUB[@]} != 32 )); then
    TLS_ERROR="server did not send an X25519 key share"
    return 1
  fi
  return 0
}

__net_tls_build_client_hello() { # CLIENT_PUB OUT
  data.array.local ch=()

  __TLS_W=()
  __net_tls_w_u16 0x0303
  data.array.local _ch_random
  data.array.local _ch_sid
  data.bytes.random 32 _ch_random
  __net_tls_w_arr _ch_random
  data.bytes.random 32 _ch_sid
  __net_tls_w_u8 32
  __net_tls_w_arr _ch_sid
  __net_tls_w_u16 2
  __net_tls_w_u16 0x1301
  __net_tls_w_u8 1
  __net_tls_w_u8 0
  ch=("${__TLS_W[@]}")
  # extensions
  data.array.local exts=()
  # server_name
  __TLS_W=()
  __net_tls_w_u16 $(( ${#__TLS_SNI} + 3 ))
  __net_tls_w_u8 0
  __net_tls_w_u16 ${#__TLS_SNI}
  __net_tls_w_ascii "$__TLS_SNI"
  exts+=(0 0 $(( (${#__TLS_W[@]} >> 8) & 255 )) $(( ${#__TLS_W[@]} & 255 )))
  exts+=("${__TLS_W[@]}")
  # supported_groups
  __TLS_W=()
  __net_tls_w_u16 2
  __net_tls_w_u16 0x001d
  exts+=(0 10 $(( (${#__TLS_W[@]} >> 8) & 255 )) $(( ${#__TLS_W[@]} & 255 )))
  exts+=("${__TLS_W[@]}")
  # signature_algorithms
  __TLS_W=()
  __net_tls_w_u16 8
  __net_tls_w_u16 0x0403
  __net_tls_w_u16 0x0503
  __net_tls_w_u16 0x0804
  __net_tls_w_u16 0x0401
  exts+=(0 13 $(( (${#__TLS_W[@]} >> 8) & 255 )) $(( ${#__TLS_W[@]} & 255 )))
  exts+=("${__TLS_W[@]}")
  # supported_versions
  __TLS_W=()
  __net_tls_w_u8 2
  __net_tls_w_u16 0x0304
  exts+=(0 43 $(( (${#__TLS_W[@]} >> 8) & 255 )) $(( ${#__TLS_W[@]} & 255 )))
  exts+=("${__TLS_W[@]}")
  # key_share
  __TLS_W=()
  __net_tls_w_u16 36
  __net_tls_w_u16 0x001d
  __net_tls_w_u16 32
  __net_tls_w_arr "$1"
  exts+=(0 51 $(( (${#__TLS_W[@]} >> 8) & 255 )) $(( ${#__TLS_W[@]} & 255 )))
  exts+=("${__TLS_W[@]}")

  ch+=($(( (${#exts[@]} >> 8) & 255 )) $(( ${#exts[@]} & 255 )))
  ch+=("${exts[@]}")

  data.array.local hs
  hs=(1)
  hs+=("$(( (${#ch[@]} >> 16) & 255 ))" "$(( (${#ch[@]} >> 8) & 255 ))" "$(( ${#ch[@]} & 255 ))")
  hs+=("${ch[@]}")
  eval "$2=(\"\${hs[@]}\")"
}

__net_tls_build_finished_msg() { # VERIFY_DATA OUT
  eval "$2=(20 0 0 32 \"\${$1[@]}\")"
}

# __net_tls_open_impl HOST PORT SNI CA_BUNDLE INSECURE PROXY   the handshake; the session keeps the traffic
# keys and what net.tls.verify needs.  No certificate is checked here.  With PROXY (host:port of an HTTP
# proxy) the connection is to the proxy and a CONNECT to HOST:PORT comes first.
__net_tls_open_impl() {
  local host=$1 port=$2 sni=$3 ca_bundle=${4:-} insecure=${5:-0} proxy=${6:-}
  local tls_started=$SECONDS
  ((__TLS_S_OPEN)) && __net_tls_close_impl
  ((insecure)) || [[ -n $ca_bundle ]] || { TLS_ERROR='the shell TLS engine needs a CA bundle or insecure mode'; return 1; }
  data.array.local client_priv client_pub
  local _tf_priv_hex
  data.bytes.random 32 client_priv
  data.array.local base=(9 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0)
  crypto.kx.x25519 client_priv base client_pub

  data.array.local client_hello
  __TLS_SNI=$sni
  __net_tls_build_client_hello client_pub client_hello

  local fd
  if [[ -n $proxy ]]; then
    if ! net.tcp.open "${proxy%:*}" "${proxy##*:}" fd; then
      TLS_ERROR="failed to connect to proxy $proxy"
      return 1
    fi
    __net_tls_proxyconnect "$fd" "$host" "$port" "$proxy" || { net.tcp.close "$fd"; return 1; }
  elif ! net.tcp.open "$host" "$port" fd; then
    TLS_ERROR="failed to connect to $host:$port"
    return 1
  fi

  # Send ClientHello as a plaintext handshake record.
  data.array.local rec
  rec=(22 3 1 $(( (${#client_hello[@]} >> 8) & 255 )) $(( ${#client_hello[@]} & 255 )) "${client_hello[@]}")
  __net_tls_sendbytes "$fd" rec || { TLS_ERROR='failed writing ClientHello'; net.tcp.close "$fd"; return 1; }
  # TLS 1.3 middlebox compatibility CCS belongs after ClientHello and before
  # the client's Finished. Send it here so slow pure-Bash certificate checks
  # do not leave middleboxes waiting for the client's first post-hello bytes.
  data.array.local ccs=(20 3 3 0 1 1)
  __net_tls_sendbytes "$fd" ccs || { TLS_ERROR='failed writing ChangeCipherSpec'; net.tcp.close "$fd"; return 1; }

  __TLS_TRANSCRIPT=("${client_hello[@]}")
  __TLS_HS_BUF=()

  # Read ServerHello (plaintext), possibly skipping ChangeCipherSpec.
  local got_sh=0
  data.array.local sh_body
  local sh_msg
  while (( got_sh == 0 )); do
    __net_tls_read_record "$fd" || { TLS_ERROR="connection closed before ServerHello"; net.tcp.close "$fd"; return 1; }
    if (( __TLS_REC_TYPE == 20 )); then continue; fi
    if (( __TLS_REC_TYPE != 22 )); then
      TLS_ERROR="unexpected record type $__TLS_REC_TYPE before ServerHello"
      net.tcp.close "$fd"; return 1
    fi
    data.array.local payload=("${__TLS_REC_PAYLOAD[@]}")
    # expect a single complete ServerHello handshake message
    local mtype=${payload[0]}
    local mlen=$(( (payload[1] << 16) | (payload[2] << 8) | payload[3] ))
    if (( mtype != 2 )) || (( mlen + 4 > ${#payload[@]} )); then
      TLS_ERROR="malformed ServerHello"
      net.tcp.close "$fd"; return 1
    fi
    sh_msg=("${payload[@]:0:mlen+4}")
    sh_body=("${payload[@]:4:mlen}")
    got_sh=1
  done

  __net_tls_parse_server_hello sh_body || { net.tcp.close "$fd"; return 1; }

  # X25519 shared secret
  data.array.local shared
  crypto.kx.x25519 client_priv __TLS_SERVER_PUB shared

  __TLS_TRANSCRIPT+=("${sh_msg[@]}")

  # ---- key schedule (TLS 1.3, SHA-256) ----
  data.array.local zeros32 empty_hash empty_ctx transcript_hash empty_msg
  data.array.repeat zeros32 32 0
  crypto.hash.sha256.bytes empty_msg empty_hash

  data.array.local early_secret derived hs_secret
  __crypto_hash_hkdf_extract zeros32 zeros32 early_secret
  __crypto_hash_hkdf_label early_secret "derived" empty_hash derived 32
  __crypto_hash_hkdf_extract derived shared hs_secret

  crypto.hash.sha256.bytes __TLS_TRANSCRIPT transcript_hash
  data.array.local c_hs_secret s_hs_secret
  __crypto_hash_hkdf_label hs_secret "c hs traffic" transcript_hash c_hs_secret 32
  __crypto_hash_hkdf_label hs_secret "s hs traffic" transcript_hash s_hs_secret 32

  data.array.local c_hs_key c_hs_iv s_hs_key s_hs_iv
  __crypto_hash_hkdf_label c_hs_secret "key" empty_ctx c_hs_key 16
  __crypto_hash_hkdf_label c_hs_secret "iv" empty_ctx c_hs_iv 12
  __crypto_hash_hkdf_label s_hs_secret "key" empty_ctx s_hs_key 16
  __crypto_hash_hkdf_label s_hs_secret "iv" empty_ctx s_hs_iv 12

  # ---- read encrypted handshake messages until Finished ----
  local server_hs_seq=0
  local got_finished=0 got_certificate=0 got_certificate_verify=0
  data.array.local cert_msg_body=() cv_sig=() cv_transcript=()
  local cv_scheme=0
  data.array.local finished_transcript_hash
  while (( got_finished == 0 )); do
    __net_tls_read_record "$fd" || { TLS_ERROR="connection closed during handshake"; net.tcp.close "$fd"; return 1; }
    if (( __TLS_REC_TYPE == 20 )); then continue; fi
    if (( __TLS_REC_TYPE != 23 )); then
      TLS_ERROR="unexpected record type $__TLS_REC_TYPE during handshake"
      net.tcp.close "$fd"; return 1
    fi
    data.array.local ct=("${__TLS_REC_PAYLOAD[@]}")
    data.array.local tag ct_only content
    local inner_type=0 ok=0
    local clen=$(( ${#ct[@]} - 16 ))
    ct_only=("${ct[@]:0:clen}")
    tag=("${ct[@]:clen:16}")
    data.array.local hdr=("${__TLS_REC_HDR[@]}")
    __net_tls_record_decrypt s_hs_key s_hs_iv "$server_hs_seq" hdr ct_only tag content inner_type ok
    server_hs_seq=$((server_hs_seq + 1))
    if (( ok == 0 )); then
      TLS_ERROR="server handshake record failed authentication"
      net.tcp.close "$fd"; return 1
    fi
    if (( inner_type != 22 )); then
      TLS_ERROR="unexpected inner content type $inner_type during handshake"
      net.tcp.close "$fd"; return 1
    fi
    __TLS_HS_BUF+=("${content[@]}")

    # consume complete handshake messages
    while (( ${#__TLS_HS_BUF[@]} >= 4 )); do
      local mt=${__TLS_HS_BUF[0]}
      local ml=$(( (__TLS_HS_BUF[1] << 16) | (__TLS_HS_BUF[2] << 8) | __TLS_HS_BUF[3] ))
      (( ${#__TLS_HS_BUF[@]} >= ml + 4 )) || break
      data.array.local msg=("${__TLS_HS_BUF[@]:0:ml+4}")
      __TLS_HS_BUF=("${__TLS_HS_BUF[@]:ml+4}")
      data.array.local msg_body=("${msg[@]:4}")
      case $mt in
        11) # Certificate
          got_certificate=1
          cert_msg_body=("${msg_body[@]}")
          __TLS_TRANSCRIPT+=("${msg[@]}") ;;
        15) # CertificateVerify
          if ((!insecure)); then
            ((got_certificate)) || { TLS_ERROR='CertificateVerify arrived before Certificate'; net.tcp.close "$fd"; return 1; }
            ((${#msg_body[@]}>=4)) || { TLS_ERROR='truncated CertificateVerify message'; net.tcp.close "$fd"; return 1; }
            cv_scheme=$(( (msg_body[0]<<8) | msg_body[1] ))
            local sig_len=$(( (msg_body[2]<<8) | msg_body[3] ))
            ((sig_len>0 && sig_len==${#msg_body[@]}-4)) || { TLS_ERROR='invalid CertificateVerify signature length'; net.tcp.close "$fd"; return 1; }
            cv_sig=("${msg_body[@]:4}")
            cv_transcript=("${__TLS_TRANSCRIPT[@]}")
            got_certificate_verify=1
          fi
          __TLS_TRANSCRIPT+=("${msg[@]}") ;;
        20) # Finished
          ((!insecure)) && ((got_certificate && got_certificate_verify)) || ((insecure)) || { TLS_ERROR='server omitted certificate authentication messages'; net.tcp.close "$fd"; return 1; }
          ((${#msg_body[@]}==32)) || { TLS_ERROR='invalid TLS Finished length'; net.tcp.close "$fd"; return 1; }
          data.array.local server_finished_key server_finished_hash expected_server_finished=()
          __crypto_hash_hkdf_label s_hs_secret 'finished' empty_ctx server_finished_key 32
          crypto.hash.sha256.bytes __TLS_TRANSCRIPT server_finished_hash
          crypto.hash.hmac.bytes server_finished_key server_finished_hash expected_server_finished
          data.bytes.eq_fast expected_server_finished msg_body || { TLS_ERROR='server Finished verification failed'; net.tcp.close "$fd"; return 1; }
          [[ ${TLS_DEBUG:-0} != 1 ]] || printf 'server Finished verified after %ds\n' "$((SECONDS-tls_started))" >&2
          __TLS_TRANSCRIPT+=("${msg[@]}")
          got_finished=1 ;;
        *) __TLS_TRANSCRIPT+=("${msg[@]}") ;;
      esac
    done
  done

  crypto.hash.sha256.bytes __TLS_TRANSCRIPT finished_transcript_hash

  # ---- application secrets ----
  data.array.local derived2 master_secret
  __crypto_hash_hkdf_label hs_secret "derived" empty_hash derived2 32
  __crypto_hash_hkdf_extract derived2 zeros32 master_secret
  data.array.local c_ap_secret s_ap_secret
  __crypto_hash_hkdf_label master_secret "c ap traffic" finished_transcript_hash c_ap_secret 32
  __crypto_hash_hkdf_label master_secret "s ap traffic" finished_transcript_hash s_ap_secret 32
  data.array.local c_ap_key c_ap_iv s_ap_key s_ap_iv
  __crypto_hash_hkdf_label c_ap_secret "key" empty_ctx c_ap_key 16
  __crypto_hash_hkdf_label c_ap_secret "iv" empty_ctx c_ap_iv 12
  __crypto_hash_hkdf_label s_ap_secret "key" empty_ctx s_ap_key 16
  __crypto_hash_hkdf_label s_ap_secret "iv" empty_ctx s_ap_iv 12

  # ---- client Finished ----
  data.array.local finished_key verify_data finished_msg
  __crypto_hash_hkdf_label c_hs_secret "finished" empty_ctx finished_key 32
  crypto.hash.hmac.bytes finished_key finished_transcript_hash verify_data
  __net_tls_build_finished_msg verify_data finished_msg

  data.array.local fin_rec
  __net_tls_record_encrypt c_hs_key c_hs_iv 0 finished_msg 22 fin_rec
  __net_tls_sendbytes "$fd" fin_rec || { TLS_ERROR='failed writing Finished record'; net.tcp.close "$fd"; return 1; }


  # the session
  __TLS_S_FD=$fd __TLS_S_OPEN=1 __TLS_S_EOF=0 __TLS_S_CSEQ=0 __TLS_S_SSEQ=0 __TLS_S_VERIFIED=0
  __TLS_S_SNI=$sni __TLS_S_CA=$ca_bundle __TLS_S_INSECURE=$insecure __TLS_S_CVSCHEME=$cv_scheme
  __TLS_S_CKEY=("${c_ap_key[@]}") __TLS_S_CIV=("${c_ap_iv[@]}")
  __TLS_S_SKEY=("${s_ap_key[@]}") __TLS_S_SIV=("${s_ap_iv[@]}")
  __TLS_S_CERT=("${cert_msg_body[@]}") __TLS_S_CVSIG=("${cv_sig[@]}") __TLS_S_CVTRANS=("${cv_transcript[@]}")
  __TLS_S_BUF=()
  [[ ${TLS_DEBUG:-0} != 1 ]] || printf 'handshake done after %ds\n' "$((SECONDS-tls_started))" >&2
  return 0
}

# __net_tls_send_impl ARRAY   send the bytes as application data records (16 KB each)
__net_tls_send_impl() {
  local off=0 total chunk=16384
  data.array.local piece app_rec
  eval "total=\${#$1[@]}"
  while (( off < total )); do
    eval "piece=(\"\${$1[@]:off:chunk}\")"
    __net_tls_record_encrypt __TLS_S_CKEY __TLS_S_CIV "$__TLS_S_CSEQ" piece 23 app_rec
    __net_tls_sendbytes "$__TLS_S_FD" app_rec || { TLS_ERROR='failed writing application data'; __TLS_S_EOF=1; return 1; }
    __TLS_S_CSEQ=$((__TLS_S_CSEQ + 1))
    off=$((off + chunk))
  done
  return 0
}

# __net_tls_fill   decrypt the next application data record onto __TLS_S_BUF.  Status 1 when the
# connection ends (closed, close_notify or another alert, or a record that fails to decrypt).
__net_tls_fill() {
  ((__TLS_S_EOF)) && return 1
  data.array.local ct ct_only tag content hdr
  local clen inner_type ok
  while :; do
    __net_tls_read_record "$__TLS_S_FD" || { __TLS_S_EOF=1; return 1; }
    (( __TLS_REC_TYPE == 20 )) && continue
    (( __TLS_REC_TYPE == 23 )) || { __TLS_S_EOF=1; return 1; }
    ct=("${__TLS_REC_PAYLOAD[@]}")
    clen=$(( ${#ct[@]} - 16 ))
    (( clen >= 0 )) || { __TLS_S_EOF=1; return 1; }
    ct_only=("${ct[@]:0:clen}") tag=("${ct[@]:clen:16}") hdr=("${__TLS_REC_HDR[@]}")
    inner_type=0 ok=0
    __net_tls_record_decrypt __TLS_S_SKEY __TLS_S_SIV "$__TLS_S_SSEQ" hdr ct_only tag content inner_type ok || { __TLS_S_EOF=1; return 1; }
    __TLS_S_SSEQ=$((__TLS_S_SSEQ + 1))
    case $inner_type in
      23) __TLS_S_BUF+=("${content[@]}"); TLS_GOT=$((TLS_GOT + ${#content[@]})); return 0 ;;
      21) __TLS_S_EOF=1; return 1 ;;       # an alert: close_notify, or an error
      *) ;;                                # NewSessionTicket and other handshake messages
    esac
  done
}

# __net_tls_b2s ARRAY START END OUTVAR   bytes START..END-1 of ARRAY as text (header lines)
__net_tls_b2s() {
  local _bs_c _bs_b _bs_o=
  data.array.local _bs_s
  eval "_bs_s=(\"\${$1[@]:$2:$(( $3 - $2 ))}\")"
  for _bs_b in "${_bs_s[@]}"; do
    printf -v _bs_c '\\%03o' "$_bs_b"
    printf -v _bs_c "$_bs_c"
    _bs_o+=$_bs_c
  done
  shell.retvar "$4" "$_bs_o"
}

# __net_tls_findcrlf FROM [DOUBLE]   the index just after the first CRLF (CRLFCRLF with DOUBLE=1) in
# __TLS_S_BUF at or after FROM, in __net_tls_at; reads more records as needed.  Status 1 at the end.
__net_tls_findcrlf() {
  local i=$1 double=${2:-0} n
  while :; do
    n=${#__TLS_S_BUF[@]}
    if ((double)); then
      for ((; i + 3 < n; i++)); do
        if (( __TLS_S_BUF[i] == 13 && __TLS_S_BUF[i+1] == 10 && __TLS_S_BUF[i+2] == 13 && __TLS_S_BUF[i+3] == 10 )); then
          __net_tls_at=$((i + 4)); return 0
        fi
      done
    else
      for ((; i + 1 < n; i++)); do
        if (( __TLS_S_BUF[i] == 13 && __TLS_S_BUF[i+1] == 10 )); then
          __net_tls_at=$((i + 2)); return 0
        fi
      done
    fi
    __net_tls_fill || return 1
  done
}

# __net_tls_need COUNT   read records until __TLS_S_BUF holds COUNT bytes; status 1 at the end
__net_tls_need() {
  while (( ${#__TLS_S_BUF[@]} < $1 )); do __net_tls_fill || return 1; done
}

# The response goes to its file as it is parsed, and the request is read from its file a record at a
# time (IO.md section 7.1), so neither is ever in memory whole: __TLS_S_BUF holds a header block or a
# record, and a request body is never sliced out of one big array (each slice costs the array's size).

# __net_tls_flush COUNT FILE   append the first COUNT bytes of __TLS_S_BUF to FILE and drop them from
# the buffer; status 1 when FILE cannot be written
__net_tls_flush() {
  (( $1 > 0 )) || return 0
  data.array.local _tfl_out
  _tfl_out=("${__TLS_S_BUF[@]:0:$1}")
  __TLS_S_BUF=("${__TLS_S_BUF[@]:$1}")
  data.bytes.write _tfl_out >>"$2"
}

# __net_tls_stream COUNT FILE   the next COUNT bytes of the connection to FILE, a record at a time;
# status 1 when the connection ends first, 2 when FILE cannot be written
__net_tls_stream() {
  local _tst_left=$1 _tst_k
  while (( _tst_left > 0 )); do
    (( ${#__TLS_S_BUF[@]} )) || __net_tls_fill || return 1
    _tst_k=${#__TLS_S_BUF[@]}
    (( _tst_k <= _tst_left )) || _tst_k=$_tst_left
    __net_tls_flush "$_tst_k" "$2" || return 2
    (( _tst_left -= _tst_k, 1 ))
  done
  return 0
}

# __net_tls_drain FILE   every byte until the connection ends to FILE, a record at a time; status 1
# when FILE cannot be written
__net_tls_drain() {
  while :; do
    __net_tls_flush "${#__TLS_S_BUF[@]}" "$1" || return 1
    __net_tls_fill || return 0
  done
}

# __net_tls_sendfile_piece PIECE   io.each's callback for __net_tls_sendfile: one chunk of the file as
# one application data record.  Its own TLS_ERROR says why it failed (io.each only reports status 4).
__net_tls_sendfile_piece() {
  data.array.local _tsp_rec
  __net_tls_record_encrypt __TLS_S_CKEY __TLS_S_CIV "$__TLS_S_CSEQ" "$1" 23 _tsp_rec ||
    { TLS_ERROR='failed encrypting application data'; return 1; }
  __net_tls_sendbytes "$__TLS_S_FD" _tsp_rec ||
    { TLS_ERROR='failed writing application data'; __TLS_S_EOF=1; return 1; }
  __TLS_S_CSEQ=$((__TLS_S_CSEQ + 1))
}

# __net_tls_sendfile FILE   send the bytes of FILE as application data records, 16 KB read at a time
# with io.fd and io.each; status 1 with TLS_ERROR when FILE cannot be read or the connection fails
__net_tls_sendfile() {
  local _tsf_fd _tsf_rc
  io.fd.open _tsf_fd r "$1" || { TLS_ERROR="cannot read $1"; return 1; }
  io.each io.fd.read "$_tsf_fd" 16384 __net_tls_sendfile_piece
  _tsf_rc=$?
  io.fd.close "$_tsf_fd"
  case $_tsf_rc in
    0) return 0 ;;
    4) return 1 ;;                                 # the callback failed and set TLS_ERROR
    *) TLS_ERROR="cannot read $1"; return 1 ;;    # the reader failed (2, 3)
  esac
}

# __net_tls_exchange_impl REQUEST_FILE RESPONSE_FILE HEAD   see exchange
__net_tls_exchange_impl() {
  local reqf=$1 respf=$2 head=${3:-0}
  TLS_REUSABLE=0 TLS_GOT=0
  ((__TLS_S_OPEN)) && ((!__TLS_S_EOF)) || { TLS_ERROR='no open TLS connection'; return 1; }
  : >"$respf" 2>/dev/null || { TLS_ERROR="cannot write $respf"; return 1; }
  __net_tls_sendfile "$reqf" || return 1
  local start=0 hend status text lc len chunked close keep ver end p size line
  while :; do   # the header block; 1xx interim responses are kept and skipped
    if ! __net_tls_findcrlf "$start" 1; then
      (( ${#__TLS_S_BUF[@]} > 0 )) || { TLS_ERROR='the connection closed before a response'; return 1; }
      __net_tls_flush "${#__TLS_S_BUF[@]}" "$respf" || { TLS_ERROR="cannot write $respf"; return 1; }
      return 0
    fi
    hend=$__net_tls_at
    __net_tls_b2s __TLS_S_BUF "$start" "$hend" text
    status=${text#* }; status=${status%% *}; status=${status%%$'\r'*}
    [[ $status == 1[0-9][0-9] && $status != 101 ]] || break
    start=$hend
  done
  str.lower "$text" lc
  ver=${lc%% *}
  len= chunked=0 close=0 keep=0
  local nl=$'\n' re
  re="${nl}content-length:[[:space:]]*([0-9]+)"; [[ $lc =~ $re ]] && len=${BASH_REMATCH[1]}
  re="${nl}transfer-encoding:[^${nl}]*chunked"; [[ $lc =~ $re ]] && chunked=1
  re="${nl}connection:[^${nl}]*close"; [[ $lc =~ $re ]] && close=1
  re="${nl}connection:[^${nl}]*keep-alive"; [[ $lc =~ $re ]] && keep=1
  [[ $ver == http/1.0 ]] && ((!keep)) && close=1
  # the header block is complete: it goes to the file, and from here offsets count from the body
  __net_tls_flush "$hend" "$respf" || { TLS_ERROR="cannot write $respf"; return 1; }
  local rc=0
  if ((head)) || [[ $status == 204 || $status == 304 ]]; then
    :
  elif ((chunked)); then
    p=0
    while :; do
      __net_tls_findcrlf "$p" || { TLS_ERROR='the connection closed inside a chunked body'; return 1; }
      __net_tls_b2s __TLS_S_BUF "$p" "$((__net_tls_at - 2))" line
      line=${line%%;*}; line=${line//[[:space:]]/}
      [[ $line =~ ^[0-9A-Fa-f]+$ ]] || { TLS_ERROR="bad chunk size: $line"; return 1; }
      size=$((16#$line))
      p=$__net_tls_at
      if ((size == 0)); then   # the trailer section ends with an empty line
        __net_tls_need $((p + 2)) || { TLS_ERROR='the connection closed inside a chunked body'; return 1; }
        if (( __TLS_S_BUF[p] == 13 && __TLS_S_BUF[p+1] == 10 )); then end=$((p + 2))
        else __net_tls_findcrlf "$p" 1 || { TLS_ERROR='the connection closed inside the trailers'; return 1; }; end=$__net_tls_at
        fi
        __net_tls_flush "$end" "$respf" || { TLS_ERROR="cannot write $respf"; return 1; }
        break
      fi
      # the size line, then the chunk and its CRLF straight to the file
      __net_tls_flush "$p" "$respf" || { TLS_ERROR="cannot write $respf"; return 1; }
      p=0
      __net_tls_stream $((size + 2)) "$respf" || rc=$?
      ((rc == 0)) || { ((rc == 2)) && TLS_ERROR="cannot write $respf" || TLS_ERROR='the connection closed inside a chunked body'; return 1; }
    done
  elif [[ -n $len ]]; then
    __net_tls_stream $((10#$len)) "$respf" || rc=$?
    ((rc == 0)) || { ((rc == 2)) && TLS_ERROR="cannot write $respf" || TLS_ERROR='the connection closed inside the body'; return 1; }
  else   # the body ends with the connection
    __net_tls_drain "$respf" || { TLS_ERROR="cannot write $respf"; return 1; }
    close=1
  fi
  ((close)) || ((__TLS_S_EOF)) || TLS_REUSABLE=1
  return 0
}

# __net_tls_readall   every application byte until the connection ends, onto __TLS_S_BUF
__net_tls_readall() { while __net_tls_fill; do :; done; }

# __net_tls_certificate_list BODY OUT   the certificates of a TLS 1.3 Certificate message (RFC 8446,
# 4.4.2: a context, then a list of entries, each a DER certificate and its extensions) into the array
# OUT, one DER certificate in hex per element, the leaf first.  Status 1 with TLS_ERROR when malformed.
__net_tls_certificate_list() {
  local _tcl_p _tcl_list _tcl_len _tcl_ext _tcl_hex _tcl_n
  data.array.local _tcl_body _tcl_cert=() _tcl_out=()
  eval "_tcl_body=(\"\${$1[@]}\")"
  _tcl_n=${#_tcl_body[@]}
  ((_tcl_n >= 4)) || { TLS_ERROR='truncated TLS Certificate message'; return 1; }
  _tcl_p=$((1 + _tcl_body[0]))
  ((_tcl_p + 3 <= _tcl_n)) || { TLS_ERROR='truncated TLS Certificate message'; return 1; }
  _tcl_list=$(( (_tcl_body[_tcl_p]<<16) | (_tcl_body[_tcl_p+1]<<8) | _tcl_body[_tcl_p+2] )); _tcl_p=$((_tcl_p + 3))
  ((_tcl_p + _tcl_list == _tcl_n && _tcl_list > 0)) || { TLS_ERROR='invalid TLS certificate list length'; return 1; }
  while ((_tcl_p < _tcl_n)); do
    ((_tcl_p + 3 <= _tcl_n)) || { TLS_ERROR='truncated certificate in TLS Certificate message'; return 1; }
    _tcl_len=$(( (_tcl_body[_tcl_p]<<16) | (_tcl_body[_tcl_p+1]<<8) | _tcl_body[_tcl_p+2] )); _tcl_p=$((_tcl_p + 3))
    ((_tcl_len > 0 && _tcl_p + _tcl_len + 2 <= _tcl_n)) || { TLS_ERROR='truncated certificate in TLS Certificate message'; return 1; }
    _tcl_cert=("${_tcl_body[@]:_tcl_p:_tcl_len}"); _tcl_p=$((_tcl_p + _tcl_len))
    _tcl_ext=$(( (_tcl_body[_tcl_p]<<8) | _tcl_body[_tcl_p+1] )); _tcl_p=$((_tcl_p + 2))
    ((_tcl_p + _tcl_ext <= _tcl_n)) || { TLS_ERROR='truncated certificate in TLS Certificate message'; return 1; }
    data.bytes.tohex _tcl_cert _tcl_hex || return 1
    _tcl_out+=("$_tcl_hex")
    _tcl_p=$((_tcl_p + _tcl_ext))
  done
  eval "$2=(\"\${_tcl_out[@]}\")"
}

# __net_tls_certificate_verify SCHEME TRANSCRIPT SIGNATURE LEAFMAP   check the server's CertificateVerify
# signature (RFC 8446, 4.4.3) with the leaf's key (LEAFMAP: crypto.x509.parse fields).  The signed
# content is 64 spaces, the context string, a 0 byte and the transcript hash, which is SHA-256 (the
# hash of the one cipher suite, TLS_AES_128_GCM_SHA256) whatever the signature scheme; the scheme says
# how the content is hashed and signed.  Status 1 with TLS_ERROR when it is not valid.
__net_tls_certificate_verify() {
  local _tcv_scheme=$1 _tcv_type _tcv_h1 _tcv_h2 _tcv_i _tcv_c _tcv_s='TLS 1.3, server CertificateVerify'
  data.array.local _tcv_th=() _tcv_msg=() _tcv_dg=() _tcv_k1=() _tcv_k2=()
  data.map.get "$4" key_type _tcv_type
  case $_tcv_scheme in
    2052|1025) [[ $_tcv_type == rsa ]] || { TLS_ERROR="CertificateVerify scheme $_tcv_scheme does not fit the certificate's $_tcv_type key"; return 1; }
               data.map.get "$4" rsa_n _tcv_h1; data.map.get "$4" rsa_e _tcv_h2 ;;
    1027|1283) [[ $_tcv_type == ec ]] || { TLS_ERROR="CertificateVerify scheme $_tcv_scheme does not fit the certificate's $_tcv_type key"; return 1; }
               data.map.get "$4" ec_x _tcv_h1; data.map.get "$4" ec_y _tcv_h2 ;;
    *) TLS_ERROR="unsupported TLS CertificateVerify signature scheme $_tcv_scheme"; return 1 ;;
  esac
  data.bytes.fromhex "$_tcv_h1" _tcv_k1 && data.bytes.fromhex "$_tcv_h2" _tcv_k2 || { TLS_ERROR='bad certificate key'; return 1; }
  crypto.hash.sha256.bytes "$2" _tcv_th
  for ((_tcv_i = 0; _tcv_i < 64; _tcv_i++)); do _tcv_msg+=(32); done
  for ((_tcv_i = 0; _tcv_i < ${#_tcv_s}; _tcv_i++)); do printf -v _tcv_c '%d' "'${_tcv_s:_tcv_i:1}"; _tcv_msg+=("$_tcv_c"); done
  _tcv_msg+=(0 "${_tcv_th[@]}")
  case $_tcv_scheme in
    2052) crypto.hash.sha256.bytes _tcv_msg _tcv_dg; crypto.sig.rsa_pss _tcv_k1 _tcv_k2 "$3" _tcv_dg ;;           # rsa_pss_rsae_sha256
    1025) crypto.hash.sha256.bytes _tcv_msg _tcv_dg; crypto.sig.rsa_pkcs1 _tcv_k1 _tcv_k2 "$3" _tcv_dg ;;         # rsa_pkcs1_sha256
    1027) crypto.hash.sha256.bytes _tcv_msg _tcv_dg; crypto.sig.ecdsa _tcv_k1 _tcv_k2 "$3" _tcv_dg ;;             # ecdsa_secp256r1_sha256
    1283) crypto.hash.sha384.bytes _tcv_msg _tcv_dg; crypto.sig.ecdsa _tcv_k1 _tcv_k2 "$3" _tcv_dg ;;             # ecdsa_secp384r1_sha384
  esac || { TLS_ERROR='CertificateVerify signature failed'; return 1; }
}

# __net_tls_verify_impl [-s]   check the session's certificate chain for its SNI against its CA bundle,
# and the CertificateVerify signature; -s skips the chain (already checked: same chain as an earlier
# connection).  Status 0 at once for an insecure session.
__net_tls_verify_impl() {
  local skip=0 tls_started=$SECONDS
  data.array.local _vi_chain=() _vi_der=()
  data.map.local _vi_leaf
  [[ ${1:-} == -s ]] && skip=1
  ((__TLS_S_INSECURE)) && return 0
  ((__TLS_S_VERIFIED)) && return 0
  [[ -n $__TLS_S_CA ]] || { TLS_ERROR='the shell TLS engine needs a CA bundle or insecure mode'; return 1; }
  __net_tls_certificate_list __TLS_S_CERT _vi_chain || return 1
  if ((!skip)); then
    crypto.x509.verify_chain "$__TLS_S_SNI" "$__TLS_S_CA" _vi_chain _vi_leaf || {
      TLS_ERROR="${X509_ERROR:-server certificate validation failed}"; return 1;
    }
    [[ ${TLS_DEBUG:-0} != 1 ]] || printf 'certificate chain verified after %ds\n' "$((SECONDS-tls_started))" >&2
  else
    # the chain was checked elsewhere (another connection, maybe another process): parse the leaf
    # here for the key the CertificateVerify signature is checked with
    data.bytes.fromhex "${_vi_chain[0]}" _vi_der && crypto.x509.parse _vi_der _vi_leaf || {
      TLS_ERROR="${X509_ERROR:-bad Certificate message}"; return 1;
    }
  fi
  __net_tls_certificate_verify "$__TLS_S_CVSCHEME" __TLS_S_CVTRANS __TLS_S_CVSIG _vi_leaf || return 1
  [[ ${TLS_DEBUG:-0} != 1 ]] || printf 'CertificateVerify accepted after %ds\n' "$((SECONDS-tls_started))" >&2
  __TLS_S_VERIFIED=1
  return 0
}

# __net_tls_close_impl   end the connection (a close_notify alert first, when it is still up)
__net_tls_close_impl() {
  ((__TLS_S_OPEN)) || return 0
  if ((!__TLS_S_EOF)); then
    data.array.local alert=(1 0) rec
    __net_tls_record_encrypt __TLS_S_CKEY __TLS_S_CIV "$__TLS_S_CSEQ" alert 21 rec
    __net_tls_sendbytes "$__TLS_S_FD" rec 2>/dev/null
  fi
  net.tcp.close "$__TLS_S_FD"
  __TLS_S_OPEN=0 __TLS_S_EOF=1 __TLS_S_FD= __TLS_S_BUF=()
  return 0
}

# The public functions: set +u around the work (the crypto code was written without it), and a
# fresh TLS_ERROR.
__net_tls_wrap() {
  local old_opts=$- rc=0
  set +u
  TLS_ERROR=
  "$@" || rc=$?
  [[ $old_opts == *u* ]] && set -u
  return "$rc"
}

# net.tls.open HOST PORT SNI [CA_BUNDLE] [INSECURE] [PROXY]: see open
__net_tls_open() { [[ $# -ge 3 ]] || return 2; __net_tls_wrap __net_tls_open_impl "$1" "$2" "$3" "${4:-}" "${5:-0}" "${6:-}"; }
# net.tls.exchange REQUEST_FILE RESPONSE_FILE [HEAD]: see exchange
__net_tls_exchange() { [[ $# -ge 2 ]] || return 2; __net_tls_wrap __net_tls_exchange_impl "$1" "$2" "${3:-0}"; }
# net.tls.verify [-s]: see verify
__net_tls_verify() { __net_tls_wrap __net_tls_verify_impl "$@"; }
# net.tls.close: see close
__net_tls_close() { __net_tls_close_impl; }
# net.tls.isopen: see isopen
__net_tls_isopen() { ((__TLS_S_OPEN)) && ((!__TLS_S_EOF)); }
# __net_tls_detach   forget the connection without a word to the server: its descriptor is closed in
# this process only.  For a subshell that runs net.tls.verify while its parent keeps the connection.
__net_tls_detach() {
  ((__TLS_S_OPEN)) && net.tcp.close "$__TLS_S_FD"
  __TLS_S_OPEN=0 __TLS_S_EOF=1 __TLS_S_FD= __TLS_S_BUF=()
  return 0
}
# __net_tls_chain OUTVAR   the session's certificate chain as one string, to compare connections
__net_tls_chain() { shell.retvar "$1" "${__TLS_S_CERT[*]}"; }
