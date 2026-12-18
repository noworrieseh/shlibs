# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See session.  zsh: the TLS 1.3 client of session.bash (TLS_AES_128_GCM_SHA256, X25519; no ALPN,
# resumption or client certificates), written again for zsh, on the zsh crypto files (lib/crypto,
# lib/crypto/x509) and net.tcp.  The protocol code follows session.bash step by step; what differs:
#   - no namerefs: a byte array passed by name is read with data.array.slice or appended with
#     data.array.concat (all elements whatever ksh_arrays says) and assigned with data.array.fill;
#     scalar results with ${(P)NAME::=VALUE};
#   - every function that indexes arrays sets localoptions with ksh_arrays (the byte offsets are
#     0-based, as in bash) and c_precedences; __net_tls_wrap also sets typeset_silent (a second
#     "local x" in one function would print x) and unset (the bash code's "set +u");
#   - zsh tools for the byte scans of an HTTP response: the next CR is found with the subscript
#     flag ${__TLS_S_BUF[(ib:FROM:)13]} instead of a loop over every byte; the header text is one
#     printf of octal escapes; the record padding is stripped with ${pt[(I)<1->]} (the last nonzero
#     byte); lower case is ${(L)text}, and the header regexes use bash_rematch.
#   - "status" is a read-only special parameter in zsh, so the HTTP status code is "code" here.
# TLS_DEBUG=1 prints timings to stderr.

shlibs.import data.bytes.fromhex data.bytes.fromstr data.bytes.random data.bytes.read data.bytes.write data.bytes.eq_fast data.array.repeat data.array.local data.array.slice data.array.concat data.array.clear data.array.fill crypto.hash.sha256.bytes crypto.hash.hmac.bytes crypto.hash.hkdf crypto.aead.gcmseal crypto.aead.gcmopen crypto.kx.x25519
shlibs.import crypto.x509.verify_chain crypto.x509.parse crypto.sig.ecdsa crypto.sig.rsa_pkcs1 crypto.sig.rsa_pss crypto.hash.sha384.bytes
shlibs.import data.map.local data.map.get data.bytes.tohex net.tcp.open net.tcp.close net.tcp.recv
shlibs.import io.fd.open io.fd.read io.fd.close io.each
shlibs.import net.tls._proxyconnect

# __net_tls_sendbytes FD ARRAY   write a byte array to the descriptor.  A close_notify (or a final request) can
# land after the peer has closed its socket: the write ignores SIGPIPE, as session.dash's does, so that does not
# end the caller's shell (silently: under load the server's close came first and killed the test).  (No `exit`
# in the subshell: zsh would run the script's zshexit hooks there.)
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
__TLS_REC_TYPE= __TLS_REC_HDR=() __TLS_REC_PAYLOAD=() __TLS_SERVER_PUB=()

__net_tls_w_reset() { __TLS_W=(); }
__net_tls_w_u8() { __TLS_W+=($(( $1 & 255 ))); }
__net_tls_w_u16() { __TLS_W+=($(( ($1 >> 8) & 255 )) $(( $1 & 255 ))); }
__net_tls_w_u24() { __TLS_W+=($(( ($1 >> 16) & 255 )) $(( ($1 >> 8) & 255 )) $(( $1 & 255 ))); }
__net_tls_w_arr() {
  data.array.concat __TLS_W "$1" || return 2
}
__net_tls_w_ascii() { data.array.local _wa; data.bytes.fromstr "$1" _wa; __TLS_W+=("${_wa[@]}"); }

# __net_tls_nonce IV SEQ OUT   the per-record nonce: IV with the sequence number xored into its last 8 bytes
__net_tls_nonce() {
  setopt localoptions ksharrays cprecedences
  data.array.local _rn_n=("${(@P)${:-$1[@]}}")
  local -i _rn_i _rn_seq=$2
  for ((_rn_i = 0; _rn_i < 8; _rn_i++)); do
    _rn_n[4+_rn_i]=$(( _rn_n[4+_rn_i] ^ (_rn_seq >> 8 * (7 - _rn_i) & 255) ))
  done
  data.array.fill "$3" "${_rn_n[@]}"
}

# Encrypt a TLSInnerPlaintext (content + type) into an application_data record.
__net_tls_record_encrypt() { # KEY IV SEQ CONTENT INNER_TYPE OUT_RECORD
  setopt localoptions ksharrays cprecedences
  data.array.local _ra_nonce _ra_pt=("${(@P)${:-$4[@]}}" "$5") _ra_ct _ra_tag _ra_hdr
  local -i _ra_clen
  __net_tls_nonce "$2" "$3" _ra_nonce
  # the AAD is the record header, whose length field is the ciphertext's: GCM's output is as long
  # as its input, plus the 16-byte tag, so the header is known before encrypting (once)
  _ra_clen=$(( ${#_ra_pt[@]} + 16 ))
  _ra_hdr=(23 3 3 $(( (_ra_clen >> 8) & 255 )) $(( _ra_clen & 255 )))
  __crypto_aead_gcm_crypt "$1" _ra_nonce _ra_hdr _ra_pt _ra_ct _ra_tag
  data.array.fill "$6" "${_ra_hdr[@]}" "${_ra_ct[@]}" "${_ra_tag[@]}"
}

# Decrypt an application_data record payload (after the 5-byte header).
__net_tls_record_decrypt() { # KEY IV SEQ HEADER CT TAG OUT_CONTENT OUT_TYPE OK
  setopt localoptions ksharrays cprecedences
  data.array.local _rd_nonce _rd_pt
  local -i _rd_ok=0 _rd_idx
  __net_tls_nonce "$2" "$3" _rd_nonce
  __crypto_aead_gcm_decrypt "$1" _rd_nonce "$4" "$5" "$6" _rd_pt _rd_ok
  : ${(P)9::=$_rd_ok}
  if (( _rd_ok == 0 )); then
    data.array.clear "$7"; : ${(P)8::=-1}; return 1
  fi
  # strip the trailing zero padding; the last nonzero byte is the content type.  The (I) flag
  # finds it in one step; it counts from 1 (0: none), so it is read without ksh_arrays.
  setopt noksharrays
  _rd_idx=$(( ${_rd_pt[(I)<1->]} - 1 ))
  setopt ksharrays
  if (( _rd_idx < 0 )); then data.array.clear "$7"; : ${(P)8::=-1}; return 1; fi
  : ${(P)8::=${_rd_pt[_rd_idx]}}
  data.array.fill "$7" "${_rd_pt[@]:0:$_rd_idx}"
  return 0
}

# Read one TLS record from FD. Sets __TLS_REC_TYPE, __TLS_REC_HDR, __TLS_REC_PAYLOAD.
__net_tls_read_record() { # FD
  setopt localoptions ksharrays cprecedences
  data.array.local _rr_hdr
  local -i _rr_len
  net.tcp.recv "$1" 5 _rr_hdr || return 1
  __TLS_REC_TYPE=${_rr_hdr[0]}
  __TLS_REC_HDR=("${_rr_hdr[@]}")
  _rr_len=$(( (_rr_hdr[3] << 8) | _rr_hdr[4] ))
  __TLS_REC_PAYLOAD=()
  (( _rr_len > 0 )) && { net.tcp.recv "$1" "$_rr_len" __TLS_REC_PAYLOAD || return 1; }
  return 0
}

# Parse an X25519 key_share extension from a ServerHello extensions blob.
__net_tls_parse_server_hello() { # BODY
  setopt localoptions ksharrays cprecedences
  data.array.local _sh=("${(@P)${:-$1[@]}}")
  local -i pos=0 sid_len cipher ext_total ext_end etype elen group klen
  local hex
  # body: legacy_version(2) random(32) sid_len(1) sid cipher(2) compression(1) extensions
  pos=$((pos + 2 + 32))
  sid_len=${_sh[pos]}; pos=$((pos + 1 + sid_len))
  cipher=$(( (_sh[pos] << 8) | _sh[pos+1] )); pos=$((pos + 3))
  if (( cipher != 0x1301 )); then
    printf -v hex '%04x' "$cipher"
    TLS_ERROR="server selected unsupported cipher 0x$hex"
    return 1
  fi
  ext_total=$(( (_sh[pos] << 8) | _sh[pos+1] )); pos=$((pos + 2))
  ext_end=$((pos + ext_total))
  __TLS_SERVER_PUB=()
  while (( pos + 4 <= ext_end )); do
    etype=$(( (_sh[pos] << 8) | _sh[pos+1] ))
    elen=$(( (_sh[pos+2] << 8) | _sh[pos+3] ))
    pos=$((pos + 4))
    if (( etype == 0x0033 )); then # key_share
      group=$(( (_sh[pos] << 8) | _sh[pos+1] ))
      klen=$(( (_sh[pos+2] << 8) | _sh[pos+3] ))
      if (( group != 0x001d )); then
        printf -v hex '%04x' "$group"
        TLS_ERROR="server selected unsupported group 0x$hex"
        return 1
      fi
      __TLS_SERVER_PUB=("${_sh[@]:$((pos + 4)):$klen}")
    fi
    pos=$((pos + elen))
  done
  if (( ${#__TLS_SERVER_PUB[@]} != 32 )); then
    TLS_ERROR="server did not send an X25519 key share"
    return 1
  fi
  return 0
}

# __net_tls_ext TYPE   append the extension TYPE with the body in __TLS_W to the caller's exts
__net_tls_ext() {
  exts+=($(( ($1 >> 8) & 255 )) $(( $1 & 255 )) $(( (${#__TLS_W[@]} >> 8) & 255 )) $(( ${#__TLS_W[@]} & 255 )) "${__TLS_W[@]}")
}

__net_tls_build_client_hello() { # CLIENT_PUB OUT
  setopt localoptions ksharrays cprecedences
  data.array.local ch exts hs _ch_sid
  data.array.local _ch_random

  __TLS_W=()
  __net_tls_w_u16 0x0303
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
  # server_name
  __TLS_W=()
  __net_tls_w_u16 $(( ${#__TLS_SNI} + 3 ))
  __net_tls_w_u8 0
  __net_tls_w_u16 ${#__TLS_SNI}
  __net_tls_w_ascii "$__TLS_SNI"
  __net_tls_ext 0x0000
  # supported_groups
  __TLS_W=()
  __net_tls_w_u16 2
  __net_tls_w_u16 0x001d
  __net_tls_ext 0x000a
  # signature_algorithms
  __TLS_W=()
  __net_tls_w_u16 8
  __net_tls_w_u16 0x0403
  __net_tls_w_u16 0x0503
  __net_tls_w_u16 0x0804
  __net_tls_w_u16 0x0401
  __net_tls_ext 0x000d
  # supported_versions
  __TLS_W=()
  __net_tls_w_u8 2
  __net_tls_w_u16 0x0304
  __net_tls_ext 0x002b
  # key_share
  __TLS_W=()
  __net_tls_w_u16 36
  __net_tls_w_u16 0x001d
  __net_tls_w_u16 32
  __net_tls_w_arr "$1"
  __net_tls_ext 0x0033

  ch+=($(( (${#exts[@]} >> 8) & 255 )) $(( ${#exts[@]} & 255 )) "${exts[@]}")
  hs=(1 $(( (${#ch[@]} >> 16) & 255 )) $(( (${#ch[@]} >> 8) & 255 )) $(( ${#ch[@]} & 255 )) "${ch[@]}")
  data.array.fill "$2" "${hs[@]}"
}

__net_tls_build_finished_msg() { # VERIFY_DATA OUT
  data.array.fill "$2" 20 0 0 32 "${(@P)${:-$1[@]}}"
}

# __net_tls_hs_fail MESSAGE   set TLS_ERROR, close the caller's fd; status 1
__net_tls_hs_fail() { TLS_ERROR=$1; net.tcp.close "$fd"; return 1; }

# __net_tls_open_impl HOST PORT SNI CA_BUNDLE INSECURE PROXY   the handshake; the session keeps the traffic
# keys and what net.tls.verify needs.  No certificate is checked here.  With PROXY (host:port of an HTTP
# proxy) the connection is to the proxy and a CONNECT to HOST:PORT comes first.
__net_tls_open_impl() {
  setopt localoptions ksharrays cprecedences typesetsilent
  local host=$1 port=$2 sni=$3 ca_bundle=${4:-} insecure=${5:-0} proxy=${6:-}
  local -i tls_started=$SECONDS
  ((__TLS_S_OPEN)) && __net_tls_close_impl
  ((insecure)) || [[ -n $ca_bundle ]] || { TLS_ERROR='the shell TLS engine needs a CA bundle or insecure mode'; return 1; }
  data.array.local client_priv client_pub client_hello rec ccs payload sh_msg sh_body shared
  data.array.local zeros32 empty_hash empty_ctx transcript_hash empty_msg early_secret derived hs_secret
  data.array.local c_hs_secret s_hs_secret c_hs_key c_hs_iv s_hs_key s_hs_iv
  data.array.local cert_msg_body cv_sig cv_transcript finished_transcript_hash
  data.array.local ct tag ct_only content hdr msg msg_body server_finished_key server_finished_hash expected_server_finished
  data.array.local derived2 master_secret c_ap_secret s_ap_secret c_ap_key c_ap_iv s_ap_key s_ap_iv
  data.array.local finished_key verify_data finished_msg fin_rec
  data.array.local base=(9 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0)
  local _tf_priv_hex fd
  local -i got_sh=0 mtype mlen server_hs_seq=0 got_finished=0 got_certificate=0 got_certificate_verify=0
  local -i cv_scheme=0 clen inner_type ok mt ml sig_len

  data.bytes.random 32 client_priv
  crypto.kx.x25519 client_priv base client_pub

  __TLS_SNI=$sni
  __net_tls_build_client_hello client_pub client_hello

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
  rec=(22 3 1 $(( (${#client_hello[@]} >> 8) & 255 )) $(( ${#client_hello[@]} & 255 )) "${client_hello[@]}")
  __net_tls_sendbytes "$fd" rec || { __net_tls_hs_fail 'failed writing ClientHello'; return 1; }
  # TLS 1.3 middlebox compatibility CCS belongs after ClientHello and before the client's Finished;
  # sent here so slow certificate checks do not leave middleboxes waiting.
  ccs=(20 3 3 0 1 1)
  __net_tls_sendbytes "$fd" ccs || { __net_tls_hs_fail 'failed writing ChangeCipherSpec'; return 1; }

  __TLS_TRANSCRIPT=("${client_hello[@]}")
  __TLS_HS_BUF=()

  # Read ServerHello (plaintext), possibly skipping ChangeCipherSpec.
  while (( got_sh == 0 )); do
    __net_tls_read_record "$fd" || { __net_tls_hs_fail "connection closed before ServerHello"; return 1; }
    (( __TLS_REC_TYPE == 20 )) && continue
    (( __TLS_REC_TYPE == 22 )) || { __net_tls_hs_fail "unexpected record type $__TLS_REC_TYPE before ServerHello"; return 1; }
    payload=("${__TLS_REC_PAYLOAD[@]}")
    # expect a single complete ServerHello handshake message
    mtype=${payload[0]}
    mlen=$(( (payload[1] << 16) | (payload[2] << 8) | payload[3] ))
    if (( mtype != 2 )) || (( mlen + 4 > ${#payload[@]} )); then
      __net_tls_hs_fail "malformed ServerHello"; return 1
    fi
    sh_msg=("${payload[@]:0:$((mlen + 4))}")
    sh_body=("${payload[@]:4:$mlen}")
    got_sh=1
  done

  __net_tls_parse_server_hello sh_body || { net.tcp.close "$fd"; return 1; }

  # X25519 shared secret
  crypto.kx.x25519 client_priv __TLS_SERVER_PUB shared

  __TLS_TRANSCRIPT+=("${sh_msg[@]}")

  # ---- key schedule (TLS 1.3, SHA-256) ----
  data.array.repeat zeros32 32 0
  crypto.hash.sha256.bytes empty_msg empty_hash

  __crypto_hash_hkdf_extract zeros32 zeros32 early_secret
  __crypto_hash_hkdf_label early_secret "derived" empty_hash derived 32
  __crypto_hash_hkdf_extract derived shared hs_secret

  crypto.hash.sha256.bytes __TLS_TRANSCRIPT transcript_hash
  __crypto_hash_hkdf_label hs_secret "c hs traffic" transcript_hash c_hs_secret 32
  __crypto_hash_hkdf_label hs_secret "s hs traffic" transcript_hash s_hs_secret 32

  __crypto_hash_hkdf_label c_hs_secret "key" empty_ctx c_hs_key 16
  __crypto_hash_hkdf_label c_hs_secret "iv" empty_ctx c_hs_iv 12
  __crypto_hash_hkdf_label s_hs_secret "key" empty_ctx s_hs_key 16
  __crypto_hash_hkdf_label s_hs_secret "iv" empty_ctx s_hs_iv 12

  # ---- read encrypted handshake messages until Finished ----
  while (( got_finished == 0 )); do
    __net_tls_read_record "$fd" || { __net_tls_hs_fail "connection closed during handshake"; return 1; }
    (( __TLS_REC_TYPE == 20 )) && continue
    (( __TLS_REC_TYPE == 23 )) || { __net_tls_hs_fail "unexpected record type $__TLS_REC_TYPE during handshake"; return 1; }
    ct=("${__TLS_REC_PAYLOAD[@]}")
    inner_type=0 ok=0
    clen=$(( ${#ct[@]} - 16 ))
    (( clen >= 0 )) || { __net_tls_hs_fail "server handshake record failed authentication"; return 1; }
    ct_only=("${ct[@]:0:$clen}")
    tag=("${ct[@]:$clen:16}")
    hdr=("${__TLS_REC_HDR[@]}")
    __net_tls_record_decrypt s_hs_key s_hs_iv "$server_hs_seq" hdr ct_only tag content inner_type ok
    server_hs_seq=$((server_hs_seq + 1))
    (( ok )) || { __net_tls_hs_fail "server handshake record failed authentication"; return 1; }
    (( inner_type == 22 )) || { __net_tls_hs_fail "unexpected inner content type $inner_type during handshake"; return 1; }
    __TLS_HS_BUF+=("${content[@]}")

    # consume complete handshake messages
    while (( ${#__TLS_HS_BUF[@]} >= 4 )); do
      mt=${__TLS_HS_BUF[0]}
      ml=$(( (__TLS_HS_BUF[1] << 16) | (__TLS_HS_BUF[2] << 8) | __TLS_HS_BUF[3] ))
      (( ${#__TLS_HS_BUF[@]} >= ml + 4 )) || break
      msg=("${__TLS_HS_BUF[@]:0:$((ml + 4))}")
      __TLS_HS_BUF=("${__TLS_HS_BUF[@]:$((ml + 4))}")
      msg_body=("${msg[@]:4}")
      case $mt in
        11) # Certificate
          got_certificate=1
          cert_msg_body=("${msg_body[@]}")
          __TLS_TRANSCRIPT+=("${msg[@]}") ;;
        15) # CertificateVerify
          if ((!insecure)); then
            ((got_certificate)) || { __net_tls_hs_fail 'CertificateVerify arrived before Certificate'; return 1; }
            ((${#msg_body[@]} >= 4)) || { __net_tls_hs_fail 'truncated CertificateVerify message'; return 1; }
            cv_scheme=$(( (msg_body[0] << 8) | msg_body[1] ))
            sig_len=$(( (msg_body[2] << 8) | msg_body[3] ))
            ((sig_len > 0 && sig_len == ${#msg_body[@]} - 4)) || { __net_tls_hs_fail 'invalid CertificateVerify signature length'; return 1; }
            cv_sig=("${msg_body[@]:4}")
            cv_transcript=("${__TLS_TRANSCRIPT[@]}")
            got_certificate_verify=1
          fi
          __TLS_TRANSCRIPT+=("${msg[@]}") ;;
        20) # Finished
          ((!insecure)) && ((got_certificate && got_certificate_verify)) || ((insecure)) || { __net_tls_hs_fail 'server omitted certificate authentication messages'; return 1; }
          ((${#msg_body[@]} == 32)) || { __net_tls_hs_fail 'invalid TLS Finished length'; return 1; }
          __crypto_hash_hkdf_label s_hs_secret 'finished' empty_ctx server_finished_key 32
          crypto.hash.sha256.bytes __TLS_TRANSCRIPT server_finished_hash
          crypto.hash.hmac.bytes server_finished_key server_finished_hash expected_server_finished
          data.bytes.eq_fast expected_server_finished msg_body || { __net_tls_hs_fail 'server Finished verification failed'; return 1; }
          [[ ${TLS_DEBUG:-0} != 1 ]] || printf 'server Finished verified after %ds\n' "$((SECONDS - tls_started))" >&2
          __TLS_TRANSCRIPT+=("${msg[@]}")
          got_finished=1 ;;
        *) __TLS_TRANSCRIPT+=("${msg[@]}") ;;
      esac
    done
  done

  crypto.hash.sha256.bytes __TLS_TRANSCRIPT finished_transcript_hash

  # ---- application secrets ----
  __crypto_hash_hkdf_label hs_secret "derived" empty_hash derived2 32
  __crypto_hash_hkdf_extract derived2 zeros32 master_secret
  __crypto_hash_hkdf_label master_secret "c ap traffic" finished_transcript_hash c_ap_secret 32
  __crypto_hash_hkdf_label master_secret "s ap traffic" finished_transcript_hash s_ap_secret 32
  __crypto_hash_hkdf_label c_ap_secret "key" empty_ctx c_ap_key 16
  __crypto_hash_hkdf_label c_ap_secret "iv" empty_ctx c_ap_iv 12
  __crypto_hash_hkdf_label s_ap_secret "key" empty_ctx s_ap_key 16
  __crypto_hash_hkdf_label s_ap_secret "iv" empty_ctx s_ap_iv 12

  # ---- client Finished ----
  __crypto_hash_hkdf_label c_hs_secret "finished" empty_ctx finished_key 32
  crypto.hash.hmac.bytes finished_key finished_transcript_hash verify_data
  __net_tls_build_finished_msg verify_data finished_msg

  __net_tls_record_encrypt c_hs_key c_hs_iv 0 finished_msg 22 fin_rec
  __net_tls_sendbytes "$fd" fin_rec || { __net_tls_hs_fail 'failed writing Finished record'; return 1; }

  # the session
  __TLS_S_FD=$fd __TLS_S_OPEN=1 __TLS_S_EOF=0 __TLS_S_CSEQ=0 __TLS_S_SSEQ=0 __TLS_S_VERIFIED=0
  __TLS_S_SNI=$sni __TLS_S_CA=$ca_bundle __TLS_S_INSECURE=$insecure __TLS_S_CVSCHEME=$cv_scheme
  __TLS_S_CKEY=("${c_ap_key[@]}") __TLS_S_CIV=("${c_ap_iv[@]}")
  __TLS_S_SKEY=("${s_ap_key[@]}") __TLS_S_SIV=("${s_ap_iv[@]}")
  __TLS_S_CERT=("${cert_msg_body[@]}") __TLS_S_CVSIG=("${cv_sig[@]}") __TLS_S_CVTRANS=("${cv_transcript[@]}")
  __TLS_S_BUF=()
  [[ ${TLS_DEBUG:-0} != 1 ]] || printf 'handshake done after %ds\n' "$((SECONDS - tls_started))" >&2
  return 0
}

# __net_tls_send_impl ARRAY   send the bytes as application data records (16 KB each)
__net_tls_send_impl() {
  setopt localoptions ksharrays cprecedences
  data.array.local _ts_in=("${(@P)${:-$1[@]}}") _ts_piece _ts_rec
  local -i _ts_off=0 _ts_total=${#_ts_in[@]} _ts_chunk=16384
  while (( _ts_off < _ts_total )); do
    _ts_piece=("${_ts_in[@]:$_ts_off:$_ts_chunk}")
    __net_tls_record_encrypt __TLS_S_CKEY __TLS_S_CIV "$__TLS_S_CSEQ" _ts_piece 23 _ts_rec
    __net_tls_sendbytes "$__TLS_S_FD" _ts_rec || { TLS_ERROR='failed writing application data'; __TLS_S_EOF=1; return 1; }
    __TLS_S_CSEQ=$((__TLS_S_CSEQ + 1))
    _ts_off=$((_ts_off + _ts_chunk))
  done
  return 0
}

# __net_tls_fill   decrypt the next application data record onto __TLS_S_BUF.  Status 1 when the
# connection ends (closed, close_notify or another alert, or a record that fails to decrypt).
__net_tls_fill() {
  setopt localoptions ksharrays cprecedences
  ((__TLS_S_EOF)) && return 1
  data.array.local _tf_ct _tf_ctonly _tf_tag _tf_content _tf_hdr
  local -i _tf_clen _tf_type _tf_ok
  while :; do
    __net_tls_read_record "$__TLS_S_FD" || { __TLS_S_EOF=1; return 1; }
    (( __TLS_REC_TYPE == 20 )) && continue
    (( __TLS_REC_TYPE == 23 )) || { __TLS_S_EOF=1; return 1; }
    _tf_ct=("${__TLS_REC_PAYLOAD[@]}")
    _tf_clen=$(( ${#_tf_ct[@]} - 16 ))
    (( _tf_clen >= 0 )) || { __TLS_S_EOF=1; return 1; }
    _tf_ctonly=("${_tf_ct[@]:0:$_tf_clen}") _tf_tag=("${_tf_ct[@]:$_tf_clen:16}") _tf_hdr=("${__TLS_REC_HDR[@]}")
    _tf_type=0 _tf_ok=0
    __net_tls_record_decrypt __TLS_S_SKEY __TLS_S_SIV "$__TLS_S_SSEQ" _tf_hdr _tf_ctonly _tf_tag _tf_content _tf_type _tf_ok || { __TLS_S_EOF=1; return 1; }
    __TLS_S_SSEQ=$((__TLS_S_SSEQ + 1))
    case $_tf_type in
      23) __TLS_S_BUF+=("${_tf_content[@]}"); TLS_GOT=$((TLS_GOT + ${#_tf_content[@]})); return 0 ;;
      21) __TLS_S_EOF=1; return 1 ;;       # an alert: close_notify, or an error
      *) ;;                                # NewSessionTicket and other handshake messages
    esac
  done
}

# __net_tls_b2s ARRAY START END OUTVAR   bytes START..END-1 of ARRAY as text (header lines): one
# printf makes the octal escapes of all of them, a second one the text
__net_tls_b2s() {
  setopt localoptions ksharrays
  data.array.local _bs_a=("${(@P)${:-$1[@]}}")
  local _bs_f=
  _bs_a=("${_bs_a[@]:$2:$(($3 - $2))}")
  (( ${#_bs_a[@]} )) && printf -v _bs_f '\\%03o' "${_bs_a[@]}"
  printf -v "$4" "$_bs_f"
}

# __net_tls_findcrlf FROM [DOUBLE]   the index just after the first CRLF (CRLFCRLF with DOUBLE=1) in
# __TLS_S_BUF at or after FROM, in __net_tls_at; reads more records as needed.  Status 1 at the end.
# Each candidate is the next CR, found by the subscript flag (ib:FROM+1:) rather than a loop over
# bytes (the result counts from 0 under ksh_arrays, the start from 1); it is the buffer's length
# when there is none.
__net_tls_findcrlf() {
  setopt localoptions ksharrays cprecedences
  local -i _fc_i=$1 _fc_d=${2:-0} _fc_n
  while :; do
    _fc_n=${#__TLS_S_BUF[@]}
    while :; do
      _fc_i=${__TLS_S_BUF[(ib:_fc_i+1:)13]}     # (ib:N:) counts N from 1 even under ksh_arrays
      if ((_fc_d)); then
        (( _fc_i + 3 < _fc_n )) || break
        if (( __TLS_S_BUF[_fc_i+1] == 10 && __TLS_S_BUF[_fc_i+2] == 13 && __TLS_S_BUF[_fc_i+3] == 10 )); then
          __net_tls_at=$((_fc_i + 4)); return 0
        fi
      else
        (( _fc_i + 1 < _fc_n )) || break
        if (( __TLS_S_BUF[_fc_i+1] == 10 )); then
          __net_tls_at=$((_fc_i + 2)); return 0
        fi
      fi
      _fc_i=$((_fc_i + 1))
    done
    # nothing complete yet: read on, and look again from the last CR (or the old end)
    __net_tls_fill || return 1
  done
}

# __net_tls_need COUNT   read records until __TLS_S_BUF holds COUNT bytes; status 1 at the end
__net_tls_need() {
  while (( ${#__TLS_S_BUF[@]} < $1 )); do __net_tls_fill || return 1; done
}

# The response goes to its file as it is parsed, and the request is read from its file a record at a
# time (IO.md section 7.1), as in session.bash: __TLS_S_BUF holds a header block or a record.

# __net_tls_flush COUNT FILE   append the first COUNT bytes of __TLS_S_BUF to FILE and drop them from
# the buffer; status 1 when FILE cannot be written
__net_tls_flush() {
  setopt localoptions ksharrays cprecedences
  (( $1 > 0 )) || return 0
  data.array.local _tfl_out
  _tfl_out=("${__TLS_S_BUF[@]:0:$1}")
  __TLS_S_BUF=("${__TLS_S_BUF[@]:$1}")
  data.bytes.write _tfl_out >>"$2"
}

# __net_tls_stream COUNT FILE   the next COUNT bytes of the connection to FILE, a record at a time;
# status 1 when the connection ends first, 2 when FILE cannot be written
__net_tls_stream() {
  setopt localoptions ksharrays cprecedences
  local -i _tst_left=$1 _tst_k
  while (( _tst_left > 0 )); do
    (( ${#__TLS_S_BUF[@]} )) || __net_tls_fill || return 1
    _tst_k=${#__TLS_S_BUF[@]}
    (( _tst_k <= _tst_left )) || _tst_k=$_tst_left
    __net_tls_flush "$_tst_k" "$2" || return 2
    (( _tst_left -= _tst_k, 1 ))
  done
  return 0
}

# __net_tls_drain FILE   every byte until the connection ends to FILE; status 1 when FILE cannot be
# written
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
  local _tsf_fd
  local -i _tsf_rc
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
  setopt localoptions ksharrays cprecedences bashrematch typesetsilent
  local reqf=$1 respf=$2 head=${3:-0}
  TLS_REUSABLE=0 TLS_GOT=0
  ((__TLS_S_OPEN)) && ((!__TLS_S_EOF)) || { TLS_ERROR='no open TLS connection'; return 1; }
  local -i start=0 hend end p size chunked=0 close=0 keep=0 rc=0
  local code text lc len= ver line nl=$'\n' re
  : >"$respf" 2>/dev/null || { TLS_ERROR="cannot write $respf"; return 1; }
  __net_tls_sendfile "$reqf" || return 1
  while :; do   # the header block; 1xx interim responses are kept and skipped
    if ! __net_tls_findcrlf "$start" 1; then
      (( ${#__TLS_S_BUF[@]} > 0 )) || { TLS_ERROR='the connection closed before a response'; return 1; }
      __net_tls_flush "${#__TLS_S_BUF[@]}" "$respf" || { TLS_ERROR="cannot write $respf"; return 1; }
      return 0
    fi
    hend=$__net_tls_at
    __net_tls_b2s __TLS_S_BUF "$start" "$hend" text
    code=${text#* }; code=${code%% *}; code=${code%%$'\r'*}
    [[ $code == 1[0-9][0-9] && $code != 101 ]] || break
    start=$hend
  done
  lc=${(L)text}
  ver=${lc%% *}
  re="${nl}content-length:[[:space:]]*([0-9]+)"; [[ $lc =~ $re ]] && len=${BASH_REMATCH[1]}
  re="${nl}transfer-encoding:[^${nl}]*chunked"; [[ $lc =~ $re ]] && chunked=1
  re="${nl}connection:[^${nl}]*close"; [[ $lc =~ $re ]] && close=1
  re="${nl}connection:[^${nl}]*keep-alive"; [[ $lc =~ $re ]] && keep=1
  [[ $ver == http/1.0 ]] && ((!keep)) && close=1
  # the header block is complete: it goes to the file, and from here offsets count from the body
  __net_tls_flush "$hend" "$respf" || { TLS_ERROR="cannot write $respf"; return 1; }
  if ((head)) || [[ $code == 204 || $code == 304 ]]; then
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
# 4.4.2) into the array OUT, one DER certificate in hex per element, the leaf first (see session.bash).
__net_tls_certificate_list() {
  data.array.local _tcl_body=("${(@P)${:-$1[@]}}") _tcl_cert _tcl_out
  setopt localoptions ksharrays cprecedences
  local -i _tcl_p _tcl_list _tcl_len _tcl_ext _tcl_n=${#_tcl_body[@]}
  local _tcl_hex
  ((_tcl_n >= 4)) || { TLS_ERROR='truncated TLS Certificate message'; return 1; }
  _tcl_p=$((1 + _tcl_body[0]))
  ((_tcl_p + 3 <= _tcl_n)) || { TLS_ERROR='truncated TLS Certificate message'; return 1; }
  _tcl_list=$(( (_tcl_body[_tcl_p]<<16) | (_tcl_body[_tcl_p+1]<<8) | _tcl_body[_tcl_p+2] )); _tcl_p=$((_tcl_p + 3))
  ((_tcl_p + _tcl_list == _tcl_n && _tcl_list > 0)) || { TLS_ERROR='invalid TLS certificate list length'; return 1; }
  while ((_tcl_p < _tcl_n)); do
    ((_tcl_p + 3 <= _tcl_n)) || { TLS_ERROR='truncated certificate in TLS Certificate message'; return 1; }
    _tcl_len=$(( (_tcl_body[_tcl_p]<<16) | (_tcl_body[_tcl_p+1]<<8) | _tcl_body[_tcl_p+2] )); _tcl_p=$((_tcl_p + 3))
    ((_tcl_len > 0 && _tcl_p + _tcl_len + 2 <= _tcl_n)) || { TLS_ERROR='truncated certificate in TLS Certificate message'; return 1; }
    _tcl_cert=("${_tcl_body[@]:$_tcl_p:$_tcl_len}"); _tcl_p=$((_tcl_p + _tcl_len))
    _tcl_ext=$(( (_tcl_body[_tcl_p]<<8) | _tcl_body[_tcl_p+1] )); _tcl_p=$((_tcl_p + 2))
    ((_tcl_p + _tcl_ext <= _tcl_n)) || { TLS_ERROR='truncated certificate in TLS Certificate message'; return 1; }
    data.bytes.tohex _tcl_cert _tcl_hex || return 1
    _tcl_out+=("$_tcl_hex")
    _tcl_p=$((_tcl_p + _tcl_ext))
  done
  data.array.fill "$2" "${_tcl_out[@]}"
}

# __net_tls_certificate_verify SCHEME TRANSCRIPT SIGNATURE LEAFMAP   check the server's CertificateVerify
# signature with the leaf's key (see session.bash: the transcript hash is SHA-256 for every scheme).
__net_tls_certificate_verify() {
  setopt localoptions ksharrays
  local _tcv_scheme=$1 _tcv_type _tcv_h1 _tcv_h2 _tcv_s='TLS 1.3, server CertificateVerify'
  local -i _tcv_i _tcv_c
  data.array.local _tcv_th _tcv_msg _tcv_dg _tcv_k1 _tcv_k2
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
  for ((_tcv_i = 0; _tcv_i < ${#_tcv_s}; _tcv_i++)); do printf -v _tcv_c '%d' "'${_tcv_s:$_tcv_i:1}"; _tcv_msg+=($_tcv_c); done
  _tcv_msg+=(0 "${_tcv_th[@]}")
  case $_tcv_scheme in
    2052) crypto.hash.sha256.bytes _tcv_msg _tcv_dg; crypto.sig.rsa_pss _tcv_k1 _tcv_k2 "$3" _tcv_dg ;;
    1025) crypto.hash.sha256.bytes _tcv_msg _tcv_dg; crypto.sig.rsa_pkcs1 _tcv_k1 _tcv_k2 "$3" _tcv_dg ;;
    1027) crypto.hash.sha256.bytes _tcv_msg _tcv_dg; crypto.sig.ecdsa _tcv_k1 _tcv_k2 "$3" _tcv_dg ;;
    1283) crypto.hash.sha384.bytes _tcv_msg _tcv_dg; crypto.sig.ecdsa _tcv_k1 _tcv_k2 "$3" _tcv_dg ;;
  esac || { TLS_ERROR='CertificateVerify signature failed'; return 1; }
}

# __net_tls_verify_impl [-s]   check the session's certificate chain for its SNI against its CA bundle,
# and the CertificateVerify signature; -s skips the chain (already checked: same chain as an earlier
# connection).  Status 0 at once for an insecure session.
__net_tls_verify_impl() {
  setopt localoptions ksharrays
  local skip=0
  data.array.local _vi_chain _vi_der
  data.map.local _vi_leaf
  local -i tls_started=$SECONDS
  [[ ${1:-} == -s ]] && skip=1
  ((__TLS_S_INSECURE)) && return 0
  ((__TLS_S_VERIFIED)) && return 0
  [[ -n $__TLS_S_CA ]] || { TLS_ERROR='the shell TLS engine needs a CA bundle or insecure mode'; return 1; }
  __net_tls_certificate_list __TLS_S_CERT _vi_chain || return 1
  if ((!skip)); then
    crypto.x509.verify_chain "$__TLS_S_SNI" "$__TLS_S_CA" _vi_chain _vi_leaf || {
      TLS_ERROR="${X509_ERROR:-server certificate validation failed}"; return 1;
    }
    [[ ${TLS_DEBUG:-0} != 1 ]] || printf 'certificate chain verified after %ds\n' "$((SECONDS - tls_started))" >&2
  else
    # the chain was checked elsewhere (another connection, maybe another process): parse the leaf
    # here for the key the CertificateVerify signature is checked with
    data.bytes.fromhex "${_vi_chain[0]}" _vi_der && crypto.x509.parse _vi_der _vi_leaf || {
      TLS_ERROR="${X509_ERROR:-bad Certificate message}"; return 1;
    }
  fi
  __net_tls_certificate_verify "$__TLS_S_CVSCHEME" __TLS_S_CVTRANS __TLS_S_CVSIG _vi_leaf || return 1
  [[ ${TLS_DEBUG:-0} != 1 ]] || printf 'CertificateVerify accepted after %ds\n' "$((SECONDS - tls_started))" >&2
  __TLS_S_VERIFIED=1
  return 0
}

# __net_tls_close_impl   end the connection (a close_notify alert first, when it is still up)
__net_tls_close_impl() {
  ((__TLS_S_OPEN)) || return 0
  if ((!__TLS_S_EOF)); then
    data.array.local _tc_alert=(1 0) _tc_rec
    __net_tls_record_encrypt __TLS_S_CKEY __TLS_S_CIV "$__TLS_S_CSEQ" _tc_alert 21 _tc_rec
    __net_tls_sendbytes "$__TLS_S_FD" _tc_rec 2>/dev/null
  fi
  net.tcp.close "$__TLS_S_FD"
  __TLS_S_OPEN=0 __TLS_S_EOF=1 __TLS_S_FD= __TLS_S_BUF=()
  return 0
}

# The public functions: unset parameters allowed around the work (the bash code's "set +u"), silent
# typeset, and a fresh TLS_ERROR; localoptions restores the caller's options.
__net_tls_wrap() {
  setopt localoptions unset typesetsilent
  TLS_ERROR=
  "$@"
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
__net_tls_chain() { : ${(P)1::="${__TLS_S_CERT[*]}"}; }
