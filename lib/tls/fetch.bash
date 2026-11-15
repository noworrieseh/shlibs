
# See fetch.  bash 4.3+: bashcurl's tls_bash.sh, a TLS 1.3 client in pure bash
# (TLS_AES_128_GCM_SHA256, X25519; no ALPN, resumption or client certificates).  The certificate
# chain and CertificateVerify are checked after the connection is closed, because the pure-bash
# signature checks take longer than servers wait for the client's Finished (see DESIGN.md).
# TLS_DEBUG=1 prints timings to stderr.
# Written for bash 4.3+: an older bash runs the portable default instead.
if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/tls/fetch"; return; fi

shlibs.import crypto.util crypto.sha256 crypto.hmac crypto.hkdf crypto.gcmseal crypto.gcmopen crypto.x25519
shlibs.import x509.verify net.open net.close net.recv

TLS_VERSION=1.0

# __tls_sendbytes FD ARRAY   write a byte array to the descriptor
__tls_sendbytes() { __crypto_writeb "$2" >&"$1"; }

# Globals used while building/parsing.
__TLS_W=()
__TLS_TRANSCRIPT=()
__TLS_HS_BUF=()

__tls_w_reset() { __TLS_W=(); }
__tls_w_u8() { __TLS_W+=("$(( $1 & 255 ))"); }
__tls_w_u16() { __TLS_W+=("$(( ($1 >> 8) & 255 ))" "$(( $1 & 255 ))"); }
__tls_w_u24() { __TLS_W+=("$(( ($1 >> 16) & 255 ))" "$(( ($1 >> 8) & 255 ))" "$(( $1 & 255 ))"); }
__tls_w_arr() { local -n _wa=$1; __TLS_W+=("${_wa[@]}"); }
__tls_w_hex() { local -a _wx; __crypto_hex2b "$1" _wx; __TLS_W+=("${_wx[@]}"); }
__tls_w_ascii() {
  local s=$1 i cp
  for ((i = 0; i < ${#s}; i++)); do
    printf -v cp '%d' "'${s:i:1}"
    __TLS_W+=("$cp")
  done
}

# Encrypt a TLSInnerPlaintext (content + type) into an application_data record.
__tls_record_encrypt() { # KEY IV SEQ CONTENT INNER_TYPE OUT_RECORD
  local -n _ra_key=$1 _ra_iv=$2 _ra_content=$4 _ra_out=$6
  local seq=$3 inner=$5
  local -a nonce=("${_ra_iv[@]}")
  local i
  for ((i = 0; i < 8; i++)); do
    nonce[4+i]=$(( nonce[4+i] ^ ((seq >> (8 * (7 - i))) & 255) ))
  done
  local -a inner_pt=("${_ra_content[@]}" "$inner")
  local -a header=() ct tag
  header=(23 3 3)
  # ciphertext length unknown until encrypted; GCM aad is the header with length,
  # so encrypt first to learn length.
  __crypto_gcm_crypt _ra_key nonce header inner_pt ct tag
  local clen=$(( ${#ct[@]} + 16 ))
  header=(23 3 3 $(( (clen >> 8) & 255 )) $(( clen & 255 )))
  # re-encrypt with the correct AAD header
  __crypto_gcm_crypt _ra_key nonce header inner_pt ct tag
  _ra_out=("${header[@]}" "${ct[@]}" "${tag[@]}")
}

# Decrypt an application_data record payload (after the 5-byte header).
__tls_record_decrypt() { # KEY IV SEQ HEADER CT TAG OUT_CONTENT OUT_TYPE OK
  local -n _rd_key=$1 _rd_iv=$2 _rd_hdr=$4 _rd_ct=$5 _rd_tag=$6 _rd_out=$7
  local seq=$3
  local -n _rd_type=$8 _rd_ok=$9
  local -a nonce=("${_rd_iv[@]}")
  local i
  for ((i = 0; i < 8; i++)); do
    nonce[4+i]=$(( nonce[4+i] ^ ((seq >> (8 * (7 - i))) & 255) ))
  done
  local -a pt
  __crypto_gcm_decrypt _rd_key nonce _rd_hdr _rd_ct _rd_tag pt _rd_ok
  if (( _rd_ok == 0 )); then
    _rd_out=(); _rd_type=-1; return 1
  fi
  # strip trailing zero padding; last non-zero byte is the content type
  local n=${#pt[@]}
  local idx=$((n - 1))
  while (( idx >= 0 )) && (( pt[idx] == 0 )); do idx=$((idx - 1)); done
  if (( idx < 0 )); then _rd_out=(); _rd_type=-1; return 1; fi
  _rd_type=${pt[idx]}
  _rd_out=("${pt[@]:0:idx}")
  return 0
}

# Read one TLS record from FD. Sets __TLS_REC_TYPE, __TLS_REC_HDR, __TLS_REC_PAYLOAD.
__tls_read_record() { # FD
  local fd=$1
  local -a hdr
  net.recv "$fd" 5 hdr || return 1
  __TLS_REC_TYPE=${hdr[0]}
  __TLS_REC_HDR=("${hdr[@]}")
  local len=$(( (hdr[3] << 8) | hdr[4] ))
  __TLS_REC_PAYLOAD=()
  (( len > 0 )) && { net.recv "$fd" "$len" __TLS_REC_PAYLOAD || return 1; }
  return 0
}

# Parse an X25519 key_share extension from a ServerHello extensions blob.
__tls_parse_server_hello() { # BODY
  local -n _sh=$1
  local i=${#_sh[@]}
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

__tls_build_client_hello() { # CLIENT_PRIV_PUB OUT
  local -n _ch_pub=$1 _ch_out=$2
  local -a ch=()

  __TLS_W=()
  __tls_w_u16 0x0303
  local _ch_randhex
  local -a _ch_sid
  __crypto_randhex 32 _ch_randhex
  __tls_w_hex "$_ch_randhex"
  __crypto_randhex 32 _ch_randhex
  __crypto_hex2b "$_ch_randhex" _ch_sid
  __tls_w_u8 32
  __tls_w_arr _ch_sid
  __tls_w_u16 2
  __tls_w_u16 0x1301
  __tls_w_u8 1
  __tls_w_u8 0
  ch=("${__TLS_W[@]}")
  # extensions
  local -a exts=()
  # server_name
  __TLS_W=()
  __tls_w_u16 $(( ${#__TLS_SNI} + 3 ))
  __tls_w_u8 0
  __tls_w_u16 ${#__TLS_SNI}
  __tls_w_ascii "$__TLS_SNI"
  exts+=(0x00 0x00 $(( (${#__TLS_W[@]} >> 8) & 255 )) $(( ${#__TLS_W[@]} & 255 )))
  exts+=("${__TLS_W[@]}")
  # supported_groups
  __TLS_W=()
  __tls_w_u16 2
  __tls_w_u16 0x001d
  exts+=(0x00 0x0a $(( (${#__TLS_W[@]} >> 8) & 255 )) $(( ${#__TLS_W[@]} & 255 )))
  exts+=("${__TLS_W[@]}")
  # signature_algorithms
  __TLS_W=()
  __tls_w_u16 8
  __tls_w_u16 0x0403
  __tls_w_u16 0x0503
  __tls_w_u16 0x0804
  __tls_w_u16 0x0401
  exts+=(0x00 0x0d $(( (${#__TLS_W[@]} >> 8) & 255 )) $(( ${#__TLS_W[@]} & 255 )))
  exts+=("${__TLS_W[@]}")
  # supported_versions
  __TLS_W=()
  __tls_w_u8 2
  __tls_w_u16 0x0304
  exts+=(0x00 0x2b $(( (${#__TLS_W[@]} >> 8) & 255 )) $(( ${#__TLS_W[@]} & 255 )))
  exts+=("${__TLS_W[@]}")
  # key_share
  __TLS_W=()
  __tls_w_u16 36
  __tls_w_u16 0x001d
  __tls_w_u16 32
  __tls_w_arr _ch_pub
  exts+=(0x00 0x33 $(( (${#__TLS_W[@]} >> 8) & 255 )) $(( ${#__TLS_W[@]} & 255 )))
  exts+=("${__TLS_W[@]}")

  ch+=($(( (${#exts[@]} >> 8) & 255 )) $(( ${#exts[@]} & 255 )))
  ch+=("${exts[@]}")

  local -a hs
  hs=(1)
  hs+=("$(( (${#ch[@]} >> 16) & 255 ))" "$(( (${#ch[@]} >> 8) & 255 ))" "$(( ${#ch[@]} & 255 ))")
  hs+=("${ch[@]}")
  _ch_out=("${hs[@]}")
}

__tls_build_finished_msg() { # VERIFY_DATA OUT
  local -n _fv=$1 _fo=$2
  _fo=(20 0 0 32 "${_fv[@]}")
}

__tls_tls_fetch_impl() { # HOST PORT SNI REQ_FILE RESP_FILE CA_BUNDLE [INSECURE]
  local host=$1 port=$2 sni=$3 reqfile=$4 respfile=$5 ca_bundle=${6:-} insecure=${7:-0}
  local tls_started=$SECONDS
  local -a req
  __crypto_file2b "$reqfile" req

  local -a client_priv client_pub
  local _tf_priv_hex
  __crypto_randhex 32 _tf_priv_hex
  __crypto_hex2b "$_tf_priv_hex" client_priv
  local -a base=(9 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0)
  crypto.x25519 client_priv base client_pub

  local -a client_hello
  __TLS_SNI=$sni
  __tls_build_client_hello client_pub client_hello

  local fd
  if ! net.open "$host" "$port" fd; then
    TLS_ERROR="failed to connect to $host:$port"
    return 1
  fi

  # Send ClientHello as a plaintext handshake record.
  local -a rec
  rec=(22 3 1 $(( (${#client_hello[@]} >> 8) & 255 )) $(( ${#client_hello[@]} & 255 )) "${client_hello[@]}")
  __tls_sendbytes "$fd" rec || { TLS_ERROR='failed writing ClientHello'; net.close "$fd"; return 1; }
  # TLS 1.3 middlebox compatibility CCS belongs after ClientHello and before
  # the client's Finished. Send it here so slow pure-Bash certificate checks
  # do not leave middleboxes waiting for the client's first post-hello bytes.
  local -a ccs=(20 3 3 0 1 1)
  __tls_sendbytes "$fd" ccs || { TLS_ERROR='failed writing ChangeCipherSpec'; net.close "$fd"; return 1; }

  __TLS_TRANSCRIPT=("${client_hello[@]}")
  __TLS_HS_BUF=()

  # Read ServerHello (plaintext), possibly skipping ChangeCipherSpec.
  local got_sh=0
  local -a sh_body
  local sh_msg
  while (( got_sh == 0 )); do
    __tls_read_record "$fd" || { TLS_ERROR="connection closed before ServerHello"; net.close "$fd"; return 1; }
    if (( __TLS_REC_TYPE == 20 )); then continue; fi
    if (( __TLS_REC_TYPE != 22 )); then
      TLS_ERROR="unexpected record type $__TLS_REC_TYPE before ServerHello"
      net.close "$fd"; return 1
    fi
    local -a payload=("${__TLS_REC_PAYLOAD[@]}")
    # expect a single complete ServerHello handshake message
    local mtype=${payload[0]}
    local mlen=$(( (payload[1] << 16) | (payload[2] << 8) | payload[3] ))
    if (( mtype != 2 )) || (( mlen + 4 > ${#payload[@]} )); then
      TLS_ERROR="malformed ServerHello"
      net.close "$fd"; return 1
    fi
    sh_msg=("${payload[@]:0:mlen+4}")
    sh_body=("${payload[@]:4:mlen}")
    got_sh=1
  done

  __tls_parse_server_hello sh_body || { net.close "$fd"; return 1; }

  # X25519 shared secret
  local -a shared
  crypto.x25519 client_priv __TLS_SERVER_PUB shared

  __TLS_TRANSCRIPT+=("${sh_msg[@]}")

  # ---- key schedule (TLS 1.3, SHA-256) ----
  local -a zeros32 empty_hash empty_ctx transcript_hash empty_msg
  __crypto_zero 32 zeros32
  crypto.sha256 empty_msg empty_hash

  local -a early_secret derived hs_secret
  __crypto_hkdf_extract zeros32 zeros32 early_secret
  __crypto_hkdf_label early_secret "derived" empty_hash derived 32
  __crypto_hkdf_extract derived shared hs_secret

  crypto.sha256 __TLS_TRANSCRIPT transcript_hash
  local -a c_hs_secret s_hs_secret
  __crypto_hkdf_label hs_secret "c hs traffic" transcript_hash c_hs_secret 32
  __crypto_hkdf_label hs_secret "s hs traffic" transcript_hash s_hs_secret 32

  local -a c_hs_key c_hs_iv s_hs_key s_hs_iv
  __crypto_hkdf_label c_hs_secret "key" empty_ctx c_hs_key 16
  __crypto_hkdf_label c_hs_secret "iv" empty_ctx c_hs_iv 12
  __crypto_hkdf_label s_hs_secret "key" empty_ctx s_hs_key 16
  __crypto_hkdf_label s_hs_secret "iv" empty_ctx s_hs_iv 12

  # ---- read encrypted handshake messages until Finished ----
  local server_hs_seq=0
  local got_finished=0 got_certificate=0 got_certificate_verify=0
  local -a cert_msg_body=() cv_sig=() cv_transcript=()
  local cv_scheme=0
  local -a finished_transcript_hash
  while (( got_finished == 0 )); do
    __tls_read_record "$fd" || { TLS_ERROR="connection closed during handshake"; net.close "$fd"; return 1; }
    if (( __TLS_REC_TYPE == 20 )); then continue; fi
    if (( __TLS_REC_TYPE != 23 )); then
      TLS_ERROR="unexpected record type $__TLS_REC_TYPE during handshake"
      net.close "$fd"; return 1
    fi
    local -a ct=("${__TLS_REC_PAYLOAD[@]}")
    local -a tag ct_only content
    local inner_type=0 ok=0
    local clen=$(( ${#ct[@]} - 16 ))
    ct_only=("${ct[@]:0:clen}")
    tag=("${ct[@]:clen:16}")
    local -a hdr=("${__TLS_REC_HDR[@]}")
    __tls_record_decrypt s_hs_key s_hs_iv "$server_hs_seq" hdr ct_only tag content inner_type ok
    server_hs_seq=$((server_hs_seq + 1))
    if (( ok == 0 )); then
      TLS_ERROR="server handshake record failed authentication"
      net.close "$fd"; return 1
    fi
    if (( inner_type != 22 )); then
      TLS_ERROR="unexpected inner content type $inner_type during handshake"
      net.close "$fd"; return 1
    fi
    __TLS_HS_BUF+=("${content[@]}")

    # consume complete handshake messages
    while (( ${#__TLS_HS_BUF[@]} >= 4 )); do
      local mt=${__TLS_HS_BUF[0]}
      local ml=$(( (__TLS_HS_BUF[1] << 16) | (__TLS_HS_BUF[2] << 8) | __TLS_HS_BUF[3] ))
      (( ${#__TLS_HS_BUF[@]} >= ml + 4 )) || break
      local -a msg=("${__TLS_HS_BUF[@]:0:ml+4}")
      __TLS_HS_BUF=("${__TLS_HS_BUF[@]:ml+4}")
      local -a msg_body=("${msg[@]:4}")
      case $mt in
        11) # Certificate
          got_certificate=1
          cert_msg_body=("${msg_body[@]}")
          __TLS_TRANSCRIPT+=("${msg[@]}") ;;
        15) # CertificateVerify
          if ((!insecure)); then
            ((got_certificate)) || { TLS_ERROR='CertificateVerify arrived before Certificate'; net.close "$fd"; return 1; }
            ((${#msg_body[@]}>=4)) || { TLS_ERROR='truncated CertificateVerify message'; net.close "$fd"; return 1; }
            cv_scheme=$(( (msg_body[0]<<8) | msg_body[1] ))
            local sig_len=$(( (msg_body[2]<<8) | msg_body[3] ))
            ((sig_len>0 && sig_len==${#msg_body[@]}-4)) || { TLS_ERROR='invalid CertificateVerify signature length'; net.close "$fd"; return 1; }
            cv_sig=("${msg_body[@]:4}")
            cv_transcript=("${__TLS_TRANSCRIPT[@]}")
            got_certificate_verify=1
          fi
          __TLS_TRANSCRIPT+=("${msg[@]}") ;;
        20) # Finished
          ((!insecure)) && ((got_certificate && got_certificate_verify)) || ((insecure)) || { TLS_ERROR='server omitted certificate authentication messages'; net.close "$fd"; return 1; }
          ((${#msg_body[@]}==32)) || { TLS_ERROR='invalid TLS Finished length'; net.close "$fd"; return 1; }
          local -a server_finished_key server_finished_hash expected_server_finished=()
          __crypto_hkdf_label s_hs_secret 'finished' empty_ctx server_finished_key 32
          crypto.sha256 __TLS_TRANSCRIPT server_finished_hash
          crypto.hmac server_finished_key server_finished_hash expected_server_finished
          __crypto_eq expected_server_finished msg_body || { TLS_ERROR='server Finished verification failed'; net.close "$fd"; return 1; }
          [[ ${TLS_DEBUG:-0} != 1 ]] || printf 'server Finished verified after %ds\n' "$((SECONDS-tls_started))" >&2
          __TLS_TRANSCRIPT+=("${msg[@]}")
          got_finished=1 ;;
        *) __TLS_TRANSCRIPT+=("${msg[@]}") ;;
      esac
    done
  done

  crypto.sha256 __TLS_TRANSCRIPT finished_transcript_hash

  # ---- application secrets ----
  local -a derived2 master_secret
  __crypto_hkdf_label hs_secret "derived" empty_hash derived2 32
  __crypto_hkdf_extract derived2 zeros32 master_secret
  local -a c_ap_secret s_ap_secret
  __crypto_hkdf_label master_secret "c ap traffic" finished_transcript_hash c_ap_secret 32
  __crypto_hkdf_label master_secret "s ap traffic" finished_transcript_hash s_ap_secret 32
  local -a c_ap_key c_ap_iv s_ap_key s_ap_iv
  __crypto_hkdf_label c_ap_secret "key" empty_ctx c_ap_key 16
  __crypto_hkdf_label c_ap_secret "iv" empty_ctx c_ap_iv 12
  __crypto_hkdf_label s_ap_secret "key" empty_ctx s_ap_key 16
  __crypto_hkdf_label s_ap_secret "iv" empty_ctx s_ap_iv 12

  # ---- client Finished ----
  local -a finished_key verify_data finished_msg
  __crypto_hkdf_label c_hs_secret "finished" empty_ctx finished_key 32
  crypto.hmac finished_key finished_transcript_hash verify_data
  __tls_build_finished_msg verify_data finished_msg

  local -a fin_rec
  __tls_record_encrypt c_hs_key c_hs_iv 0 finished_msg 22 fin_rec
  __tls_sendbytes "$fd" fin_rec || { TLS_ERROR='failed writing Finished record'; net.close "$fd"; return 1; }

  # ---- application data: HTTP request ----
  local -a app_rec
  local off=0 total=${#req[@]} chunk=16384
  local app_seq=0
  while (( off < total )); do
    local -a piece=("${req[@]:off:chunk}")
    __tls_record_encrypt c_ap_key c_ap_iv "$app_seq" piece 23 app_rec
    __tls_sendbytes "$fd" app_rec || { TLS_ERROR='failed writing application data'; net.close "$fd"; return 1; }
    app_seq=$((app_seq + 1))
    off=$((off + chunk))
  done
  # ---- read application data ----
  local server_ap_seq=0
  local -a response=()
  while :; do
    __tls_read_record "$fd" || break
    if (( __TLS_REC_TYPE == 20 )); then continue; fi
    if (( __TLS_REC_TYPE != 23 )); then break; fi
    local -a ct=("${__TLS_REC_PAYLOAD[@]}")
    local clen=$(( ${#ct[@]} - 16 ))
    (( clen < 0 )) && break
    local -a ct_only=("${ct[@]:0:clen}") tag=("${ct[@]:clen:16}") content
    local inner_type=0 ok=0
    local -a hdr=("${__TLS_REC_HDR[@]}")
    __tls_record_decrypt s_ap_key s_ap_iv "$server_ap_seq" hdr ct_only tag content inner_type ok || break
    server_ap_seq=$((server_ap_seq + 1))
    if (( inner_type == 23 )); then
      response+=("${content[@]}")
    elif (( inner_type == 21 )); then
      break
    fi
    # handshake (NewSessionTicket) and others are ignored
  done
  net.close "$fd"

  if ((!insecure)); then
    [[ -n $ca_bundle ]] || { TLS_ERROR='Bash TLS requires --cacert or --insecure'; return 1; }
    __x509_tls_certificate_message cert_msg_body && __x509_verify_peer_chain "$sni" "$ca_bundle" || {
      TLS_ERROR="${X509_ERROR:-server certificate validation failed}"; return 1;
    }
    [[ ${TLS_DEBUG:-0} != 1 ]] || printf 'certificate chain verified after %ds\n' "$((SECONDS-tls_started))" >&2

    __x509_verify_certificate_verify "$cv_scheme" cv_transcript cv_sig || {
      TLS_ERROR="${X509_ERROR:-CertificateVerify signature failed}"; return 1;
    }
    [[ ${TLS_DEBUG:-0} != 1 ]] || printf 'CertificateVerify accepted after %ds\n' "$((SECONDS-tls_started))" >&2
  fi

  __crypto_writeb response >"$respfile"
  return 0
}

# Reuse one binary scratch file across all record reads in this connection.
__tls_tls_fetch() { # HOST PORT SNI REQUEST_FILE RESPONSE_FILE [CA_BUNDLE] [INSECURE]
  local read_tmp rc=0
  __crypto_mktemp bashcurl-tls-read read_tmp || return 1
  local __TLS_READ_TMP=$read_tmp
  __tls_tls_fetch_impl "$@" || rc=$?
  rm -f "$read_tmp"
  return "$rc"
}

# tls.fetch HOST PORT SNI REQUEST_FILE RESPONSE_FILE [CA_BUNDLE] [INSECURE]: see fetch.
__tls_fetch() { # HOST PORT SNI REQUEST_FILE RESPONSE_FILE [CA_BUNDLE] [INSECURE]
  local old_opts=$-
  set +u
  local rc=0
  TLS_ERROR=
  __tls_tls_fetch "$@" || rc=$?
  [[ $old_opts == *u* ]] && set -u
  return $rc
}
