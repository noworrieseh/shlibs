# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray data.array.global

# module state: data.array arrays made once, when the module is loaded (only data.array.global and
# data.array.local make arrays)
for __shlibs_arr in __TLS_S_CIV __TLS_S_SIV __TLS_S_CVSIG __TLS_S_CVTRANS; do
    data.array.isarray "$__shlibs_arr" || data.array.global "$__shlibs_arr"
done
unset __shlibs_arr
# See session.  POSIX sh (/bin/dash): the TLS 1.3 client of session.bash, step for step
# (TLS_AES_128_GCM_SHA256, X25519; no ALPN, resumption or client certificates), on the sh files of
# lib/crypto and the TCP transport of lib/net/tcp (net.tcp.open's connector helpers).  No arrays,
# [[ ]], C-style for, printf -v, $'...', ${a[@]}, ${s:i:n}, BASH_REMATCH or arithmetic expression
# variables: byte arrays are data.array.* proxies and every array element is read with data.array.get.
# TLS_DEBUG=1 prints timings to stderr.

shlibs.import data.bytes.fromhex data.bytes.fromstr data.bytes.random data.bytes.read data.bytes.write data.bytes.eq_fast data.bytes.tohex data.array.repeat data.array.local data.array.concat data.array.slice data.array.clear data.array.fill data.array.append data.array.get data.array.set data.array.length data.array.join shlibs.printf shlibs.retvar str.lower str.trim
shlibs.import crypto.hash.sha256.bytes crypto.hash.hmac.bytes crypto.hash.hkdf crypto.aead.gcmseal crypto.aead.gcmopen crypto.kx.x25519
shlibs.import crypto.x509.verify_chain crypto.x509.parse crypto.sig.ecdsa crypto.sig.rsa_pkcs1 crypto.sig.rsa_pss crypto.hash.sha384.bytes
shlibs.import data.map.local data.map.get net.tcp.open net.tcp.close net.tcp.recv net.tcp.helper.refused
shlibs.import io.fd.open io.fd.read io.fd.close io.each
shlibs.import net.tls._proxyconnect
shlibs.import ext.time.now_sec

# A CR, a TAB and a newline as variables: dash has no $'...', and quotes alone cannot hold them in a
# case pattern below.  This runs once, when the session file is sourced; shlibs.printf avoids a fork.
shlibs.printf __TLS_CR '\015'
shlibs.printf __TLS_TAB '\011'
__TLS_NL='
'

# __net_tls_sendbytes HANDLE ARRAY   write a byte array to the write end of net.tcp.open's descriptor.
# Parse the handle here rather than through __net_tcp_sh_wfd: that helper passes __ntp_r/__ntp_w as
# output names, which are __net_tcp_sh_parse's own locals under dash, so it sets the wrong variables.
__net_tls_sendbytes() {
  local __nls_r __nls_w __nls_p __nls_x
  __net_tcp_sh_parse "$1" __nls_r __nls_w __nls_p __nls_x || return 2
  # A close_notify (or a final request) can land after the peer has closed its socket.  Ignore SIGPIPE
  # in the writing process, as lib/net/http/requests does, so that does not terminate the caller's shell.
  ( trap '' PIPE; data.bytes.write "$2" ) >&"$__nls_w" 2>/dev/null
}

# The session: one connection at a time.  Set up only when this file is first sourced: sourcing it
# again (an import that does not know the module is loaded) must not forget an open connection.
if [ -z "${__TLS_S_OPEN+x}" ]; then
  __TLS_S_OPEN=0 __TLS_S_FD= __TLS_S_CSEQ=0 __TLS_S_SSEQ=0 __TLS_S_EOF=0
  __TLS_S_SNI= __TLS_S_CA= __TLS_S_INSECURE=0 __TLS_S_CVSCHEME=0 __TLS_S_VERIFIED=0
  data.array.isarray __TLS_S_CKEY || data.array.global __TLS_S_CKEY
  data.array.clear __TLS_S_CKEY
  data.array.clear __TLS_S_CIV
  data.array.isarray __TLS_S_SKEY || data.array.global __TLS_S_SKEY
  data.array.clear __TLS_S_SKEY
  data.array.clear __TLS_S_SIV
  data.array.isarray __TLS_S_CERT || data.array.global __TLS_S_CERT
  data.array.clear __TLS_S_CERT
  data.array.clear __TLS_S_CVSIG
  data.array.clear __TLS_S_CVTRANS
  data.array.isarray __TLS_S_BUF || data.array.global __TLS_S_BUF
  data.array.clear __TLS_S_BUF
  TLS_REUSABLE=0 TLS_GOT=0
fi

TLS_VERSION=1.0

# Globals used while building/parsing.
__TLS_REC_TYPE=
data.array.isarray __TLS_W || data.array.global __TLS_W
data.array.clear __TLS_W
data.array.isarray __TLS_TRANSCRIPT || data.array.global __TLS_TRANSCRIPT
data.array.clear __TLS_TRANSCRIPT
data.array.isarray __TLS_HS_BUF || data.array.global __TLS_HS_BUF
data.array.clear __TLS_HS_BUF
data.array.isarray __TLS_REC_HDR || data.array.global __TLS_REC_HDR
data.array.clear __TLS_REC_HDR
data.array.isarray __TLS_REC_PAYLOAD || data.array.global __TLS_REC_PAYLOAD
data.array.clear __TLS_REC_PAYLOAD
data.array.isarray __TLS_SERVER_PUB || data.array.global __TLS_SERVER_PUB
data.array.clear __TLS_SERVER_PUB

__net_tls_w_reset() { data.array.clear __TLS_W; }
__net_tls_w_u8() { data.array.append __TLS_W "$(( $1 & 255 ))"; }
__net_tls_w_u16() { data.array.append __TLS_W "$(( ($1 >> 8) & 255 ))" "$(( $1 & 255 ))"; }
__net_tls_w_u24() { data.array.append __TLS_W "$(( ($1 >> 16) & 255 ))" "$(( ($1 >> 8) & 255 ))" "$(( $1 & 255 ))"; }
__net_tls_w_arr() {
  data.array.concat __TLS_W "$1" || return 2
}
__net_tls_w_ascii() {
  data.array.local _wa
  data.bytes.fromstr "$1" _wa || return 2
  data.array.concat __TLS_W _wa || return 2
}

# Encrypt a TLSInnerPlaintext (content + type) into an application_data record.
__net_tls_record_encrypt() { # KEY IV SEQ CONTENT INNER_TYPE OUT_RECORD
  local _ra_key=$1 _ra_iv=$2 _ra_seq=$3 _ra_content=$4 _ra_inner=$5 _ra_out=$6
  local _ra_i _ra_v _ra_clen
  data.array.local _ra_nonce _ra_pt _ra_ct _ra_tag _ra_hdr
  data.array.slice "$_ra_iv" 0 '' _ra_nonce || return 2
  data.array.slice "$_ra_content" 0 '' _ra_pt || return 2
  data.array.append _ra_pt "$_ra_inner"
  _ra_i=0
  while [ "$_ra_i" -lt 8 ]; do
    data.array.get _ra_nonce $((4 + _ra_i)) _ra_v
    data.array.set _ra_nonce $((4 + _ra_i)) $(( _ra_v ^ ((_ra_seq >> (8 * (7 - _ra_i))) & 255) ))
    _ra_i=$((_ra_i + 1))
  done
  # the AAD is the record header, whose length field is the ciphertext's: GCM's output is as long
  # as its input, plus the 16-byte tag, so the header is known before encrypting (once)
  data.array.length _ra_pt _ra_clen
  _ra_clen=$((_ra_clen + 16))
  data.array.fill _ra_hdr 23 3 3 $(( (_ra_clen >> 8) & 255 )) $(( _ra_clen & 255 ))
  __crypto_aead_gcm_crypt "$_ra_key" _ra_nonce _ra_hdr _ra_pt _ra_ct _ra_tag || return 1
  data.array.isarray "$_ra_out" || data.array.global "$_ra_out"   # an internal output: made here if new
  data.array.clear "$_ra_out" || return 2
  data.array.concat "$_ra_out" _ra_hdr _ra_ct _ra_tag || return 2
}

# Decrypt an application_data record payload (after the 5-byte header).
__net_tls_record_decrypt() { # KEY IV SEQ HEADER CT TAG OUT_CONTENT OUT_TYPE OK
  local _rd_key=$1 _rd_iv=$2 _rd_seq=$3 _rd_hdr=$4 _rd_ct=$5 _rd_tag=$6
  local _rd_content=$7 _rd_type=$8 _rd_ok=$9
  local _rd_i _rd_v _rd_idx _rd_okv=0
  data.array.local _rd_nonce _rd_pt
  data.array.slice "$_rd_iv" 0 '' _rd_nonce || return 2
  _rd_i=0
  while [ "$_rd_i" -lt 8 ]; do
    data.array.get _rd_nonce $((4 + _rd_i)) _rd_v
    data.array.set _rd_nonce $((4 + _rd_i)) $(( _rd_v ^ ((_rd_seq >> (8 * (7 - _rd_i))) & 255) ))
    _rd_i=$((_rd_i + 1))
  done
  __crypto_aead_gcm_decrypt "$_rd_key" _rd_nonce "$_rd_hdr" "$_rd_ct" "$_rd_tag" _rd_pt _rd_okv
  shlibs.retvar "$_rd_ok" "$_rd_okv"
  if [ "$_rd_okv" -ne 1 ]; then
    data.array.isarray "$_rd_content" || data.array.global "$_rd_content"   # an internal output: made here if new
    data.array.clear "$_rd_content"
    shlibs.retvar "$_rd_type" -1
    return 1
  fi
  # strip trailing zero padding; last non-zero byte is the content type
  data.array.length _rd_pt _rd_idx
  _rd_idx=$((_rd_idx - 1))
  while [ "$_rd_idx" -ge 0 ]; do
    data.array.get _rd_pt "$_rd_idx" _rd_v
    [ "$_rd_v" -ne 0 ] && break
    _rd_idx=$((_rd_idx - 1))
  done
  if [ "$_rd_idx" -lt 0 ]; then
    data.array.isarray "$_rd_content" || data.array.global "$_rd_content"   # an internal output: made here if new
    data.array.clear "$_rd_content"
    shlibs.retvar "$_rd_type" -1
    return 1
  fi
  shlibs.retvar "$_rd_type" "$_rd_v"
  data.array.slice _rd_pt 0 "$_rd_idx" "$_rd_content"
  return 0
}

# __net_tls_sh_remap HANDLE OUTVAR   move the connection's descriptors off 4 and 5: net.http.client's
# response parser opens files on those two descriptors and closes them, which would otherwise close
# the kept connection in the middle of a request.  The connector helper and its FIFOs are unchanged;
# only TLS's copies move, to descriptors from 3, 6, 7, 8 and 9 that are not already open.
__net_tls_sh_remap() {
  [ $# -eq 2 ] || return 2
  local _mr_h=$1 _mr_out=$2 _mr_r _mr_w _mr_p _mr_x _mr_nr= _mr_nw= _mr_c
  shlibs.isvarname "$_mr_out" || return 2
  __net_tcp_sh_parse "$_mr_h" _mr_r _mr_w _mr_p _mr_x || return 2
  if [ "$_mr_r" -ne 4 ] && [ "$_mr_r" -ne 5 ] && [ "$_mr_w" -ne 4 ] && [ "$_mr_w" -ne 5 ]; then
    shlibs.retvar "$_mr_out" "$_mr_h"
    return 0
  fi
  for _mr_c in 3 6 7 8 9; do
    [ "$_mr_c" -eq "$_mr_r" ] || [ "$_mr_c" -eq "$_mr_w" ] && continue
    if ( true >&"$_mr_c" ) 2>/dev/null || ( true <&"$_mr_c" ) 2>/dev/null; then continue; fi
    if [ -z "$_mr_nr" ]; then
      _mr_nr=$_mr_c
    elif [ -z "$_mr_nw" ]; then
      _mr_nw=$_mr_c
    fi
  done
  [ -n "$_mr_nr" ] && [ -n "$_mr_nw" ] || return 1
  if [ "$_mr_r" -eq 4 ] || [ "$_mr_r" -eq 5 ]; then
    eval "exec $_mr_nr<&$_mr_r" || return 1
    eval "exec $_mr_r<&-" 2>/dev/null || :
    _mr_r=$_mr_nr
  else
    _mr_nr=
  fi
  if [ "$_mr_w" -eq 4 ] || [ "$_mr_w" -eq 5 ]; then
    eval "exec $_mr_nw>&$_mr_w" || return 1
    eval "exec $_mr_w>&-" 2>/dev/null || :
    _mr_w=$_mr_nw
  else
    _mr_nw=
  fi
  shlibs.retvar "$_mr_out" "$_mr_r $_mr_w $_mr_p $_mr_x"
}

# Read one TLS record from HANDLE. Sets __TLS_REC_TYPE, __TLS_REC_HDR, __TLS_REC_PAYLOAD.  The header and
# then the body come from net.tcp.recv, whose sh read never takes a byte past COUNT (see recv.sh).
__net_tls_read_record() { # HANDLE
  data.array.local _rr_hdr
  net.tcp.recv "$1" 5 _rr_hdr || return 1
  data.array.get _rr_hdr 0 __TLS_REC_TYPE || return 1
  data.array.slice _rr_hdr 0 '' __TLS_REC_HDR || return 2
  local _rr_b3 _rr_b4 _rr_len
  data.array.get _rr_hdr 3 _rr_b3 || return 1
  data.array.get _rr_hdr 4 _rr_b4 || return 1
  _rr_len=$(( (_rr_b3 << 8) | _rr_b4 ))
  data.array.clear __TLS_REC_PAYLOAD || return 2
  if [ "$_rr_len" -gt 0 ]; then
    net.tcp.recv "$1" "$_rr_len" __TLS_REC_PAYLOAD || return 1
  fi
  return 0
}

# Parse an X25519 key_share extension from a ServerHello extensions blob.
__net_tls_parse_server_hello() { # BODY
  data.array.local _sh
  data.array.slice "$1" 0 '' _sh || return 2
  # body: legacy_version(2) random(32) sid_len(1) sid cipher(2) compression(1) extensions
  local pos=0 _sh_v _sh_sid_len _sh_cipher _sh_ext_total _sh_ext_end _sh_n
  local _sh_etype _sh_elen _sh_group _sh_klen _sh_hex
  data.array.length _sh _sh_n
  pos=$((pos + 2 + 32))
  if [ "$_sh_n" -le "$pos" ]; then TLS_ERROR='malformed ServerHello'; return 1; fi
  data.array.get _sh "$pos" _sh_sid_len || return 1
  pos=$((pos + 1 + _sh_sid_len))
  if [ $((pos + 2)) -ge "$_sh_n" ]; then TLS_ERROR='malformed ServerHello'; return 1; fi
  data.array.get _sh "$pos" _sh_v || return 1
  _sh_cipher=$((_sh_v << 8))
  data.array.get _sh $((pos + 1)) _sh_v || return 1
  _sh_cipher=$((_sh_cipher | _sh_v))
  pos=$((pos + 2))
  pos=$((pos + 1))   # compression
  if [ "$_sh_cipher" -ne 4865 ]; then   # 0x1301; dash's [ ] does not parse hex
    shlibs.printf _sh_hex '%04x' "$_sh_cipher"
    TLS_ERROR="server selected unsupported cipher 0x$_sh_hex"
    return 1
  fi
  if [ $((pos + 2)) -gt "$_sh_n" ]; then TLS_ERROR='malformed ServerHello'; return 1; fi
  data.array.get _sh "$pos" _sh_v || return 1
  _sh_ext_total=$((_sh_v << 8))
  data.array.get _sh $((pos + 1)) _sh_v || return 1
  _sh_ext_total=$((_sh_ext_total | _sh_v))
  pos=$((pos + 2))
  _sh_ext_end=$((pos + _sh_ext_total))
  if [ "$_sh_ext_end" -gt "$_sh_n" ]; then TLS_ERROR='malformed ServerHello'; return 1; fi
  data.array.clear __TLS_SERVER_PUB || return 2
  while [ $((pos + 4)) -le "$_sh_ext_end" ]; do
    data.array.get _sh "$pos" _sh_v || return 1
    _sh_etype=$((_sh_v << 8))
    data.array.get _sh $((pos + 1)) _sh_v || return 1
    _sh_etype=$((_sh_etype | _sh_v))
    data.array.get _sh $((pos + 2)) _sh_v || return 1
    _sh_elen=$((_sh_v << 8))
    data.array.get _sh $((pos + 3)) _sh_v || return 1
    _sh_elen=$((_sh_elen | _sh_v))
    pos=$((pos + 4))
    if [ "$_sh_etype" -eq 51 ]; then     # 0x0033, key_share
      if [ $((pos + 4)) -gt "$_sh_ext_end" ]; then TLS_ERROR='malformed ServerHello'; return 1; fi
      data.array.get _sh "$pos" _sh_v || return 1
      _sh_group=$((_sh_v << 8))
      data.array.get _sh $((pos + 1)) _sh_v || return 1
      _sh_group=$((_sh_group | _sh_v))
      data.array.get _sh $((pos + 2)) _sh_v || return 1
      _sh_klen=$((_sh_v << 8))
      data.array.get _sh $((pos + 3)) _sh_v || return 1
      _sh_klen=$((_sh_klen | _sh_v))
      if [ "$_sh_group" -ne 29 ]; then     # 0x001d, x25519
        shlibs.printf _sh_hex '%04x' "$_sh_group"
        TLS_ERROR="server selected unsupported group 0x$_sh_hex"
        return 1
      fi
      if [ $((pos + 4 + _sh_klen)) -gt "$_sh_ext_end" ]; then TLS_ERROR='malformed ServerHello'; return 1; fi
      data.array.slice _sh $((pos + 4)) "$_sh_klen" __TLS_SERVER_PUB || return 2
    fi
    pos=$((pos + _sh_elen))
  done
  data.array.length __TLS_SERVER_PUB _sh_v
  if [ "$_sh_v" -ne 32 ]; then
    TLS_ERROR="server did not send an X25519 key share"
    return 1
  fi
  return 0
}

__net_tls_build_client_hello() { # CLIENT_PUB OUT
  data.array.local _bc_exts _bc_hs
  local _bc_n
  data.array.local _bc_ch _ch_random _ch_sid
  data.array.clear __TLS_W || return 2

  __net_tls_w_u16 0x0303
  data.bytes.random 32 _ch_random || return 1
  __net_tls_w_arr _ch_random || return 2
  data.bytes.random 32 _ch_sid || return 1
  __net_tls_w_u8 32
  __net_tls_w_arr _ch_sid || return 2
  __net_tls_w_u16 2
  __net_tls_w_u16 0x1301
  __net_tls_w_u8 1
  __net_tls_w_u8 0
  data.array.slice __TLS_W 0 '' _bc_ch || return 2

  # server_name
  data.array.clear __TLS_W || return 2
  __net_tls_w_u16 $(( ${#__TLS_SNI} + 3 ))
  __net_tls_w_u8 0
  __net_tls_w_u16 ${#__TLS_SNI}
  __net_tls_w_ascii "$__TLS_SNI" || return 2
  data.array.length __TLS_W _bc_n
  data.array.append _bc_exts 0 0 $(( (_bc_n >> 8) & 255 )) $(( _bc_n & 255 )) || return 2
  data.array.concat _bc_exts __TLS_W || return 2
  # supported_groups
  data.array.clear __TLS_W || return 2
  __net_tls_w_u16 2
  __net_tls_w_u16 0x001d
  data.array.length __TLS_W _bc_n
  data.array.append _bc_exts 0 10 $(( (_bc_n >> 8) & 255 )) $(( _bc_n & 255 )) || return 2
  data.array.concat _bc_exts __TLS_W || return 2
  # signature_algorithms
  data.array.clear __TLS_W || return 2
  __net_tls_w_u16 8
  __net_tls_w_u16 0x0403
  __net_tls_w_u16 0x0503
  __net_tls_w_u16 0x0804
  __net_tls_w_u16 0x0401
  data.array.length __TLS_W _bc_n
  data.array.append _bc_exts 0 13 $(( (_bc_n >> 8) & 255 )) $(( _bc_n & 255 )) || return 2
  data.array.concat _bc_exts __TLS_W || return 2
  # supported_versions
  data.array.clear __TLS_W || return 2
  __net_tls_w_u8 2
  __net_tls_w_u16 0x0304
  data.array.length __TLS_W _bc_n
  data.array.append _bc_exts 0 43 $(( (_bc_n >> 8) & 255 )) $(( _bc_n & 255 )) || return 2
  data.array.concat _bc_exts __TLS_W || return 2
  # key_share
  data.array.clear __TLS_W || return 2
  __net_tls_w_u16 36
  __net_tls_w_u16 0x001d
  __net_tls_w_u16 32
  __net_tls_w_arr "$1" || return 2
  data.array.length __TLS_W _bc_n
  data.array.append _bc_exts 0 51 $(( (_bc_n >> 8) & 255 )) $(( _bc_n & 255 )) || return 2
  data.array.concat _bc_exts __TLS_W || return 2

  data.array.length _bc_exts _bc_n
  data.array.append _bc_ch $(( (_bc_n >> 8) & 255 )) $(( _bc_n & 255 )) || return 2
  data.array.concat _bc_ch _bc_exts || return 2

  data.array.length _bc_ch _bc_n
  data.array.fill _bc_hs 1 $(( (_bc_n >> 16) & 255 )) $(( (_bc_n >> 8) & 255 )) $(( _bc_n & 255 ))
  data.array.concat _bc_hs _bc_ch || return 2
  data.array.slice _bc_hs 0 '' "$2" || return 2
}

__net_tls_build_finished_msg() { # VERIFY_DATA OUT
  data.array.clear "$2" || return 2
  data.array.append "$2" 20 0 0 32 || return 2
  data.array.concat "$2" "$1" || return 2
}

# __net_tls_hs_fail MESSAGE FD   set TLS_ERROR, close the connection, return 1
__net_tls_hs_fail() {
  TLS_ERROR=$1
  net.tcp.close "$2"
  return 1
}

# __net_tls_open_impl HOST PORT SNI CA_BUNDLE INSECURE PROXY   the handshake; the session keeps the traffic
# keys and what net.tls.verify needs.  No certificate is checked here.  With PROXY (host:port of an HTTP
# proxy) the connection is to the proxy and a CONNECT to HOST:PORT comes first.
__net_tls_open_impl() {
  data.array.local _to_shbody _to_shared _to_zeros32 _to_empty_hash _to_ctonly _to_tag _to_hdr _to_msg _to_msgbody _to_capkey _to_capiv _to_sapkey _to_sapiv
  local host=$1 port=$2 sni=$3 ca_bundle=${4:-} insecure=${5:-0} proxy=${6:-}
  local _to_ch _to_cp
  local tls_started=0 _to_now
  [ "${TLS_DEBUG:-0}" = 1 ] && { ext.time.now_sec tls_started || tls_started=; }
  [ "$__TLS_S_OPEN" -eq 0 ] || __net_tls_close_impl
  if [ "$insecure" -eq 0 ] && [ -z "$ca_bundle" ]; then
    TLS_ERROR='the shell TLS engine needs a CA bundle or insecure mode'
    return 1
  fi

  data.array.local _to_priv _to_pub _to_hello _to_rec _to_ccs _to_payload
  data.array.local _to_shmsg _to_shbody _to_shared _to_zeros32 _to_empty_hash
  data.array.local _to_empty_ctx _to_thash _to_empty_msg _to_early _to_derived
  data.array.local _to_hssecret _to_chs _to_shs _to_chkey _to_chiv _to_shkey _to_shiv
  data.array.local _to_certmsg _to_cvsig _to_cvtrans _to_fthash _to_ct
  data.array.local _to_tag _to_ctonly _to_content _to_hdr _to_msg _to_msgbody
  data.array.local _to_sfkey _to_sfhash _to_esf _to_derived2 _to_master
  data.array.local _to_cap _to_sap _to_capkey _to_capiv _to_sapkey _to_sapiv
  data.array.local _to_fkey _to_vdata _to_fmsg _to_frec _to_base
  local _to_fd _to_i _to_v _to_n _to_shseq=0 _to_got_sh=0 _to_finished=0
  local _to_got_cert=0 _to_got_cv=0 _to_cv_scheme=0 _to_mtype _to_mlen=0 _to_clen
  local _to_inner _to_ok _to_mt _to_ml _to_siglen _to_inner_type

  data.bytes.random 32 _to_priv || return 1
  data.array.fill _to_base 9 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
  crypto.kx.x25519 _to_priv _to_base _to_pub || return 1

  __TLS_SNI=$sni
  __net_tls_build_client_hello _to_pub _to_hello || return 1

  # the connection goes to the proxy when there is one, which is then asked for a tunnel to HOST:PORT
  if [ -n "$proxy" ]; then
    _to_ch=${proxy%:*} _to_cp=${proxy##*:}
  else
    _to_ch=$host _to_cp=$port
  fi
  if ! net.tcp.open "$_to_ch" "$_to_cp" _to_fd; then
    TLS_ERROR="failed to connect to ${proxy:+proxy }$_to_ch:$_to_cp"
    return 1
  fi
  # net.tcp.open may hand back descriptors 4 or 5, which net.http.client's response parser uses and closes.
  __net_tls_sh_remap "$_to_fd" _to_fd || {
    net.tcp.close "$_to_fd"
    TLS_ERROR="failed to connect to ${proxy:+proxy }$_to_ch:$_to_cp"
    return 1
  }
  if [ -n "$proxy" ]; then
    __net_tls_proxyconnect "$_to_fd" "$host" "$port" "$proxy" || { __net_tls_hs_fail "$TLS_ERROR" "$_to_fd"; return 1; }
  fi

  # Send ClientHello as a plaintext handshake record.
  data.array.length _to_hello _to_n
  data.array.fill _to_rec 22 3 1 $(( (_to_n >> 8) & 255 )) $(( _to_n & 255 ))
  data.array.concat _to_rec _to_hello || { __net_tls_hs_fail 'failed writing ClientHello' "$_to_fd"; return 1; }
  __net_tls_sendbytes "$_to_fd" _to_rec || {
    # a connector that was refused but too slow for net.tcp.helper.open -c: the refusal shows here
    if net.tcp.helper.refused "$_to_fd"; then
      __net_tls_hs_fail "failed to connect to ${proxy:+proxy }$_to_ch:$_to_cp" "$_to_fd"
    else
      __net_tls_hs_fail 'failed writing ClientHello' "$_to_fd"
    fi
    return 1
  }
  # TLS 1.3 middlebox compatibility CCS belongs after ClientHello and before
  # the client's Finished; sending it here keeps slow pure-shell checks from holding middleboxes up.
  data.array.fill _to_ccs 20 3 3 0 1 1
  __net_tls_sendbytes "$_to_fd" _to_ccs || {
    if net.tcp.helper.refused "$_to_fd"; then
      __net_tls_hs_fail "failed to connect to ${proxy:+proxy }$_to_ch:$_to_cp" "$_to_fd"
    else
      __net_tls_hs_fail 'failed writing ChangeCipherSpec' "$_to_fd"
    fi
    return 1
  }

  data.array.slice _to_hello 0 '' __TLS_TRANSCRIPT || return 2
  data.array.clear __TLS_HS_BUF || return 2

  # Read ServerHello (plaintext), possibly skipping ChangeCipherSpec.  A connector that accepted the
  # address but could not connect leaves an immediate EOF on its FIFO: that is a failed connect.
  while [ "$_to_got_sh" -eq 0 ]; do
    if ! __net_tls_read_record "$_to_fd"; then
      __net_tls_hs_fail "failed to connect to $host:$port" "$_to_fd"
      return 1
    fi
    [ "$__TLS_REC_TYPE" -eq 20 ] && continue
    if [ "$__TLS_REC_TYPE" -ne 22 ]; then
      __net_tls_hs_fail "unexpected record type $__TLS_REC_TYPE before ServerHello" "$_to_fd"
      return 1
    fi
    data.array.slice __TLS_REC_PAYLOAD 0 '' _to_payload || return 2
    # expect a single complete ServerHello handshake message
    data.array.length _to_payload _to_n
    data.array.get _to_payload 0 _to_mtype || { __net_tls_hs_fail 'malformed ServerHello' "$_to_fd"; return 1; }
    data.array.get _to_payload 1 _to_v
    _to_mlen=$((_to_v << 16))
    data.array.get _to_payload 2 _to_v
    _to_mlen=$((_to_mlen | (_to_v << 8)))
    data.array.get _to_payload 3 _to_v
    _to_mlen=$((_to_mlen | _to_v))
    if [ "$_to_mtype" -ne 2 ] || [ $((_to_mlen + 4)) -gt "$_to_n" ]; then
      __net_tls_hs_fail 'malformed ServerHello' "$_to_fd"
      return 1
    fi
    data.array.slice _to_payload 0 $((_to_mlen + 4)) _to_shmsg || return 2
    data.array.slice _to_payload 4 "$_to_mlen" _to_shbody || return 2
    _to_got_sh=1
  done

  __net_tls_parse_server_hello _to_shbody || { net.tcp.close "$_to_fd"; return 1; }

  # X25519 shared secret
  crypto.kx.x25519 _to_priv __TLS_SERVER_PUB _to_shared || { net.tcp.close "$_to_fd"; return 1; }

  data.array.concat __TLS_TRANSCRIPT _to_shmsg || return 2

  # ---- key schedule (TLS 1.3, SHA-256) ----
  data.array.repeat _to_zeros32 32 0 || return 2
  crypto.hash.sha256.bytes _to_empty_msg _to_empty_hash || return 1
  __crypto_hash_hkdf_extract _to_zeros32 _to_zeros32 _to_early || return 1
  __crypto_hash_hkdf_label _to_early "derived" _to_empty_hash _to_derived 32 || return 1
  __crypto_hash_hkdf_extract _to_derived _to_shared _to_hssecret || return 1

  crypto.hash.sha256.bytes __TLS_TRANSCRIPT _to_thash || return 1
  __crypto_hash_hkdf_label _to_hssecret "c hs traffic" _to_thash _to_chs 32 || return 1
  __crypto_hash_hkdf_label _to_hssecret "s hs traffic" _to_thash _to_shs 32 || return 1

  __crypto_hash_hkdf_label _to_chs "key" _to_empty_ctx _to_chkey 16 || return 1
  __crypto_hash_hkdf_label _to_chs "iv" _to_empty_ctx _to_chiv 12 || return 1
  __crypto_hash_hkdf_label _to_shs "key" _to_empty_ctx _to_shkey 16 || return 1
  __crypto_hash_hkdf_label _to_shs "iv" _to_empty_ctx _to_shiv 12 || return 1

  # ---- read encrypted handshake messages until Finished ----
  while [ "$_to_finished" -eq 0 ]; do
    if ! __net_tls_read_record "$_to_fd"; then
      __net_tls_hs_fail "connection closed during handshake" "$_to_fd"
      return 1
    fi
    [ "$__TLS_REC_TYPE" -eq 20 ] && continue
    if [ "$__TLS_REC_TYPE" -ne 23 ]; then
      __net_tls_hs_fail "unexpected record type $__TLS_REC_TYPE during handshake" "$_to_fd"
      return 1
    fi
    data.array.slice __TLS_REC_PAYLOAD 0 '' _to_ct || return 2
    data.array.length _to_ct _to_n
    _to_clen=$((_to_n - 16))
    if [ "$_to_clen" -lt 0 ]; then
      __net_tls_hs_fail "server handshake record failed authentication" "$_to_fd"
      return 1
    fi
    data.array.slice _to_ct 0 "$_to_clen" _to_ctonly || return 2
    data.array.slice _to_ct "$_to_clen" 16 _to_tag || return 2
    data.array.slice __TLS_REC_HDR 0 '' _to_hdr || return 2
    _to_inner_type=0 _to_ok=0
    __net_tls_record_decrypt _to_shkey _to_shiv "$_to_shseq" _to_hdr _to_ctonly _to_tag _to_content _to_inner_type _to_ok
    _to_shseq=$((_to_shseq + 1))
    if [ "$_to_ok" -ne 1 ]; then
      __net_tls_hs_fail "server handshake record failed authentication" "$_to_fd"
      return 1
    fi
    if [ "$_to_inner_type" -ne 22 ]; then
      __net_tls_hs_fail "unexpected inner content type $_to_inner_type during handshake" "$_to_fd"
      return 1
    fi
    data.array.concat __TLS_HS_BUF _to_content || return 2

    # consume complete handshake messages
    while :; do
      data.array.length __TLS_HS_BUF _to_n
      [ "$_to_n" -ge 4 ] || break
      data.array.get __TLS_HS_BUF 0 _to_mt
      data.array.get __TLS_HS_BUF 1 _to_v
      _to_ml=$((_to_v << 16))
      data.array.get __TLS_HS_BUF 2 _to_v
      _to_ml=$((_to_ml | (_to_v << 8)))
      data.array.get __TLS_HS_BUF 3 _to_v
      _to_ml=$((_to_ml | _to_v))
      [ "$_to_n" -ge $((_to_ml + 4)) ] || break
      data.array.slice __TLS_HS_BUF 0 $((_to_ml + 4)) _to_msg || return 2
      data.array.slice __TLS_HS_BUF $((_to_ml + 4)) '' __TLS_HS_BUF || return 2
      data.array.slice _to_msg 4 '' _to_msgbody || return 2
      case $_to_mt in
        11) # Certificate
          _to_got_cert=1
          data.array.slice _to_msgbody 0 '' _to_certmsg || return 2
          data.array.concat __TLS_TRANSCRIPT _to_msg || return 2 ;;
        15) # CertificateVerify
          if [ "$insecure" -eq 0 ]; then
            if [ "$_to_got_cert" -eq 0 ]; then
              __net_tls_hs_fail 'CertificateVerify arrived before Certificate' "$_to_fd"; return 1
            fi
            data.array.length _to_msgbody _to_n
            if [ "$_to_n" -lt 4 ]; then
              __net_tls_hs_fail 'truncated CertificateVerify message' "$_to_fd"; return 1
            fi
            data.array.get _to_msgbody 0 _to_v
            _to_cv_scheme=$((_to_v << 8))
            data.array.get _to_msgbody 1 _to_v
            _to_cv_scheme=$((_to_cv_scheme | _to_v))
            data.array.get _to_msgbody 2 _to_v
            _to_siglen=$((_to_v << 8))
            data.array.get _to_msgbody 3 _to_v
            _to_siglen=$((_to_siglen | _to_v))
            if [ "$_to_siglen" -le 0 ] || [ "$_to_siglen" -ne $((_to_n - 4)) ]; then
              __net_tls_hs_fail 'invalid CertificateVerify signature length' "$_to_fd"; return 1
            fi
            data.array.slice _to_msgbody 4 '' _to_cvsig || return 2
            data.array.slice __TLS_TRANSCRIPT 0 '' _to_cvtrans || return 2
            _to_got_cv=1
          fi
          data.array.concat __TLS_TRANSCRIPT _to_msg || return 2 ;;
        20) # Finished
          if [ "$insecure" -eq 0 ]; then
            if [ "$_to_got_cert" -eq 0 ] || [ "$_to_got_cv" -eq 0 ]; then
              __net_tls_hs_fail 'server omitted certificate authentication messages' "$_to_fd"; return 1
            fi
          fi
          data.array.length _to_msgbody _to_n
          if [ "$_to_n" -ne 32 ]; then
            __net_tls_hs_fail 'invalid TLS Finished length' "$_to_fd"; return 1
          fi
          __crypto_hash_hkdf_label _to_shs 'finished' _to_empty_ctx _to_sfkey 32 || return 1
          crypto.hash.sha256.bytes __TLS_TRANSCRIPT _to_sfhash || return 1
          crypto.hash.hmac.bytes _to_sfkey _to_sfhash _to_esf || return 1
          if ! data.bytes.eq_fast _to_esf _to_msgbody; then
            __net_tls_hs_fail 'server Finished verification failed' "$_to_fd"; return 1
          fi
          [ "${TLS_DEBUG:-0}" = 1 ] || :
          if [ "${TLS_DEBUG:-0}" = 1 ] && [ -n "$tls_started" ] && ext.time.now_sec _to_now; then
            printf 'server Finished verified after %ds\n' "$(( _to_now - tls_started ))" >&2
          fi
          data.array.concat __TLS_TRANSCRIPT _to_msg || return 2
          _to_finished=1 ;;
        *) data.array.concat __TLS_TRANSCRIPT _to_msg || return 2 ;;
      esac
    done
  done

  crypto.hash.sha256.bytes __TLS_TRANSCRIPT _to_fthash || return 1

  # ---- application secrets ----
  __crypto_hash_hkdf_label _to_hssecret "derived" _to_empty_hash _to_derived2 32 || return 1
  __crypto_hash_hkdf_extract _to_derived2 _to_zeros32 _to_master || return 1
  __crypto_hash_hkdf_label _to_master "c ap traffic" _to_fthash _to_cap 32 || return 1
  __crypto_hash_hkdf_label _to_master "s ap traffic" _to_fthash _to_sap 32 || return 1
  __crypto_hash_hkdf_label _to_cap "key" _to_empty_ctx _to_capkey 16 || return 1
  __crypto_hash_hkdf_label _to_cap "iv" _to_empty_ctx _to_capiv 12 || return 1
  __crypto_hash_hkdf_label _to_sap "key" _to_empty_ctx _to_sapkey 16 || return 1
  __crypto_hash_hkdf_label _to_sap "iv" _to_empty_ctx _to_sapiv 12 || return 1

  # ---- client Finished ----
  __crypto_hash_hkdf_label _to_chs "finished" _to_empty_ctx _to_fkey 32 || return 1
  crypto.hash.hmac.bytes _to_fkey _to_fthash _to_vdata || return 1
  __net_tls_build_finished_msg _to_vdata _to_fmsg || return 1
  __net_tls_record_encrypt _to_chkey _to_chiv 0 _to_fmsg 22 _to_frec || return 1
  __net_tls_sendbytes "$_to_fd" _to_frec || { __net_tls_hs_fail 'failed writing Finished record' "$_to_fd"; return 1; }

  # the session
  __TLS_S_FD=$_to_fd __TLS_S_OPEN=1 __TLS_S_EOF=0 __TLS_S_CSEQ=0 __TLS_S_SSEQ=0 __TLS_S_VERIFIED=0
  __TLS_S_SNI=$sni __TLS_S_CA=$ca_bundle __TLS_S_INSECURE=$insecure __TLS_S_CVSCHEME=$_to_cv_scheme
  data.array.slice _to_capkey 0 '' __TLS_S_CKEY || return 2
  data.array.slice _to_capiv 0 '' __TLS_S_CIV || return 2
  data.array.slice _to_sapkey 0 '' __TLS_S_SKEY || return 2
  data.array.slice _to_sapiv 0 '' __TLS_S_SIV || return 2
  data.array.slice _to_certmsg 0 '' __TLS_S_CERT || return 2
  data.array.slice _to_cvsig 0 '' __TLS_S_CVSIG || return 2
  data.array.slice _to_cvtrans 0 '' __TLS_S_CVTRANS || return 2
  data.array.clear __TLS_S_BUF || return 2
  if [ "${TLS_DEBUG:-0}" = 1 ] && [ -n "$tls_started" ] && ext.time.now_sec _to_now; then
    printf 'handshake done after %ds\n' "$(( _to_now - tls_started ))" >&2
  fi
  return 0
}

# __net_tls_send_impl ARRAY   send the bytes as application data records (16 KB each)
__net_tls_send_impl() {
  local _ts_src=$1 _ts_off=0 _ts_total _ts_chunk=16384
  data.array.local _ts_piece _ts_rec
  data.array.length "$_ts_src" _ts_total || return 2
  while [ "$_ts_off" -lt "$_ts_total" ]; do
    data.array.slice "$_ts_src" "$_ts_off" "$_ts_chunk" _ts_piece || return 2
    __net_tls_record_encrypt __TLS_S_CKEY __TLS_S_CIV "$__TLS_S_CSEQ" _ts_piece 23 _ts_rec || return 1
    __net_tls_sendbytes "$__TLS_S_FD" _ts_rec || { TLS_ERROR='failed writing application data'; __TLS_S_EOF=1; return 1; }
    __TLS_S_CSEQ=$((__TLS_S_CSEQ + 1))
    _ts_off=$((_ts_off + _ts_chunk))
  done
  return 0
}

# __net_tls_fill   decrypt the next application data record onto __TLS_S_BUF.  Status 1 when the
# connection ends (closed, close_notify or another alert, or a record that fails to decrypt).
__net_tls_fill() {
  [ "$__TLS_S_EOF" -eq 0 ] || return 1
  data.array.local _tf_ct _tf_ctonly _tf_tag _tf_content _tf_hdr
  local _tf_clen _tf_inner=0 _tf_ok=0
  while :; do
    __net_tls_read_record "$__TLS_S_FD" || { __TLS_S_EOF=1; return 1; }
    [ "$__TLS_REC_TYPE" -eq 20 ] && continue
    if [ "$__TLS_REC_TYPE" -ne 23 ]; then __TLS_S_EOF=1; return 1; fi
    data.array.slice __TLS_REC_PAYLOAD 0 '' _tf_ct || return 2
    data.array.length _tf_ct _tf_clen
    _tf_clen=$((_tf_clen - 16))
    if [ "$_tf_clen" -lt 0 ]; then __TLS_S_EOF=1; return 1; fi
    data.array.slice _tf_ct 0 "$_tf_clen" _tf_ctonly || return 2
    data.array.slice _tf_ct "$_tf_clen" 16 _tf_tag || return 2
    data.array.slice __TLS_REC_HDR 0 '' _tf_hdr || return 2
    _tf_inner=0 _tf_ok=0
    __net_tls_record_decrypt __TLS_S_SKEY __TLS_S_SIV "$__TLS_S_SSEQ" _tf_hdr _tf_ctonly _tf_tag _tf_content _tf_inner _tf_ok || { __TLS_S_EOF=1; return 1; }
    __TLS_S_SSEQ=$((__TLS_S_SSEQ + 1))
    case $_tf_inner in
      23)
        data.array.concat __TLS_S_BUF _tf_content || return 2
        data.array.length _tf_content _tf_clen
        TLS_GOT=$((TLS_GOT + _tf_clen))
        return 0 ;;
      21) __TLS_S_EOF=1; return 1 ;;      # an alert: close_notify, or an error
      *) ;;                               # NewSessionTicket and other handshake messages
    esac
  done
}

# __net_tls_b2s ARRAY START END OUTVAR   bytes START..END-1 of ARRAY as text (header lines)
__net_tls_b2s() {
  local _bs_src=$1 _bs_start=$2 _bs_end=$3 _bs_out=$4 _bs_i _bs_v _bs_n _bs_f=
  data.array.local _bs_a
  data.array.slice "$_bs_src" "$_bs_start" $((_bs_end - _bs_start)) _bs_a || return 2
  data.array.length _bs_a _bs_n
  _bs_i=0
  while [ "$_bs_i" -lt "$_bs_n" ]; do
    data.array.get _bs_a "$_bs_i" _bs_v
    _bs_f=$_bs_f\\$((_bs_v / 64))$((_bs_v / 8 % 8))$((_bs_v % 8))
    _bs_i=$((_bs_i + 1))
  done
  shlibs.printf "$_bs_out" "$_bs_f"
}

# __net_tls_findcrlf FROM [DOUBLE]   the index just after the first CRLF (CRLFCRLF with DOUBLE=1) in
# __TLS_S_BUF at or after FROM, in __net_tls_at; reads more records as needed.  Status 1 at the end.
__net_tls_findcrlf() {
  local _fc_i=$1 _fc_double=${2:-0} _fc_n _fc_c _fc_c1 _fc_c2 _fc_c3
  while :; do
    data.array.length __TLS_S_BUF _fc_n
    while [ "$_fc_i" -lt "$_fc_n" ]; do
      data.array.get __TLS_S_BUF "$_fc_i" _fc_c
      if [ "$_fc_c" -eq 13 ] && [ $((_fc_i + 1)) -lt "$_fc_n" ]; then
        data.array.get __TLS_S_BUF $((_fc_i + 1)) _fc_c1
        if [ "$_fc_c1" -eq 10 ]; then
          if [ "$_fc_double" -eq 1 ]; then
            if [ $((_fc_i + 3)) -lt "$_fc_n" ]; then
              data.array.get __TLS_S_BUF $((_fc_i + 2)) _fc_c2
              data.array.get __TLS_S_BUF $((_fc_i + 3)) _fc_c3
              if [ "$_fc_c2" -eq 13 ] && [ "$_fc_c3" -eq 10 ]; then
                __net_tls_at=$((_fc_i + 4)); return 0
              fi
            fi
          else
            __net_tls_at=$((_fc_i + 2)); return 0
          fi
        fi
      fi
      _fc_i=$((_fc_i + 1))
    done
    __net_tls_fill || return 1
  done
}

# __net_tls_need COUNT   read records until __TLS_S_BUF holds COUNT bytes; status 1 at the end
__net_tls_need() {
  local _tn_n
  while :; do
    data.array.length __TLS_S_BUF _tn_n
    [ "$_tn_n" -ge "$1" ] && return 0
    __net_tls_fill || return 1
  done
}

# The response goes to its file as it is parsed, and the request is read from its file a record at a
# time (IO.md section 7.1), as in session.bash: __TLS_S_BUF holds a header block or a record.  Under
# dash this matters most: every data.array.slice of the buffer costs one call per element, so a
# buffer that held the whole response made each slice cost the response's size.

# __net_tls_flush COUNT FILE   append the first COUNT bytes of __TLS_S_BUF to FILE and drop them from
# the buffer; status 1 when FILE cannot be written
__net_tls_flush() {
  [ "$1" -gt 0 ] || return 0
  data.array.local _tfl_out
  data.array.slice __TLS_S_BUF 0 "$1" _tfl_out || return 1
  data.array.slice __TLS_S_BUF "$1" '' __TLS_S_BUF || return 1
  data.bytes.write _tfl_out >>"$2"
}

# __net_tls_stream COUNT FILE   the next COUNT bytes of the connection to FILE, a record at a time;
# status 1 when the connection ends first, 2 when FILE cannot be written
__net_tls_stream() {
  local _tst_left=$1 _tst_k
  while [ "$_tst_left" -gt 0 ]; do
    data.array.length __TLS_S_BUF _tst_k
    if [ "$_tst_k" -eq 0 ]; then
      __net_tls_fill || return 1
      data.array.length __TLS_S_BUF _tst_k
    fi
    [ "$_tst_k" -le "$_tst_left" ] || _tst_k=$_tst_left
    __net_tls_flush "$_tst_k" "$2" || return 2
    _tst_left=$((_tst_left - _tst_k))
  done
  return 0
}

# __net_tls_drain FILE   every byte until the connection ends to FILE; status 1 when FILE cannot be
# written
__net_tls_drain() {
  local _tdr_n
  while :; do
    data.array.length __TLS_S_BUF _tdr_n
    __net_tls_flush "$_tdr_n" "$1" || return 1
    __net_tls_fill || return 0
  done
}

# __net_tls_sendfile_piece PIECE   io.each's callback for __net_tls_sendfile: one chunk of the file as
# one application data record.  Its own TLS_ERROR says why it failed (io.each only reports status 4).
# io.each's chunk is one global in sh, so nothing here may call io.each.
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

# __net_tls_no_ws STRING OUTVAR   STRING with spaces and tabs removed (chunk size lines)
__net_tls_no_ws() {
  local _nw_s=$1 _nw_r= _nw_c
  while [ -n "$_nw_s" ]; do
    _nw_c=${_nw_s%"${_nw_s#?}"}
    _nw_s=${_nw_s#?}
    case $_nw_c in
      ' '|"$__TLS_TAB") ;;
      *) _nw_r=$_nw_r$_nw_c ;;
    esac
  done
  shlibs.retvar "$2" "$_nw_r"
}

# __net_tls_exchange_impl REQUEST_FILE RESPONSE_FILE HEAD   see exchange
__net_tls_exchange_impl() {
  local reqf=$1 respf=$2 head=${3:-0}
  TLS_REUSABLE=0 TLS_GOT=0
  if [ "$__TLS_S_OPEN" -ne 1 ] || [ "$__TLS_S_EOF" -ne 0 ]; then
    TLS_ERROR='no open TLS connection'; return 1
  fi
  data.array.local _te_req _te_out
  local start=0 hend=0 status text lc ver len= chunked=0 close=0 keep=0
  local end p size line rest crline digits n rc=0
  : >"$respf" 2>/dev/null || { TLS_ERROR="cannot write $respf"; return 1; }
  __net_tls_sendfile "$reqf" || return 1
  while :; do   # the header block; 1xx interim responses are kept and skipped
    if ! __net_tls_findcrlf "$start" 1; then
      data.array.length __TLS_S_BUF n
      if [ "$n" -eq 0 ]; then TLS_ERROR='the connection closed before a response'; return 1; fi
      __net_tls_flush "$n" "$respf" || { TLS_ERROR="cannot write $respf"; return 1; }
      return 0
    fi
    hend=$__net_tls_at
    __net_tls_b2s __TLS_S_BUF "$start" "$hend" text || return 1
    status=${text#* }
    status=${status%% *}
    status=${status%$__TLS_CR}
    case $status in
      1[0-9][0-9]) [ "$status" = 101 ] && break ;;
      *) break ;;
    esac
    start=$hend
  done
  str.lower "$text" lc
  ver=${lc%% *}
  len= chunked=0 close=0 keep=0
  rest=$lc
  case $rest in
    *"$__TLS_NL"*) rest=${rest#*"$__TLS_NL"} ;;
    *) rest= ;;
  esac
  while [ -n "$rest" ]; do
    case $rest in
      *"$__TLS_NL"*) crline=${rest%%"$__TLS_NL"*}; rest=${rest#*"$__TLS_NL"} ;;
      *) crline=$rest; rest= ;;
    esac
    case $crline in
      *"$__TLS_CR") crline=${crline%$__TLS_CR} ;;
    esac
    case $crline in
      content-length:*)
        len=${crline#content-length:}
        str.trim "$len" len
        case $len in
          '') ;;
          [0-9]*) len=${len%%[!0-9]*} ;;
          *) len= ;;
        esac
        len=${len#"${len%%[!0]*}"}
        len=${len:-0}
        ;;
      transfer-encoding:*)
        case $crline in *chunked*) chunked=1 ;; esac
        ;;
      connection:*)
        case $crline in *close*) close=1 ;; esac
        case $crline in *keep-alive*) keep=1 ;; esac
        ;;
    esac
  done
  case $ver in
    http/1.0) [ "$keep" -eq 1 ] || close=1 ;;
  esac
  # the header block is complete: it goes to the file, and from here offsets count from the body
  __net_tls_flush "$hend" "$respf" || { TLS_ERROR="cannot write $respf"; return 1; }
  if [ "$head" -eq 1 ] || [ "$status" = 204 ] || [ "$status" = 304 ]; then
    :
  elif [ "$chunked" -eq 1 ]; then
    p=0
    while :; do
      __net_tls_findcrlf "$p" || { TLS_ERROR='the connection closed inside a chunked body'; return 1; }
      __net_tls_b2s __TLS_S_BUF "$p" $((__net_tls_at - 2)) line || return 1
      line=${line%%;*}
      __net_tls_no_ws "$line" line
      case $line in
        ''|*[!0123456789abcdefABCDEF]*) TLS_ERROR="bad chunk size: $line"; return 1 ;;
      esac
      size=$((0x$line))
      p=$__net_tls_at
      if [ "$size" -eq 0 ]; then   # the trailer section ends with an empty line
        __net_tls_need $((p + 2)) || { TLS_ERROR='the connection closed inside a chunked body'; return 1; }
        data.array.get __TLS_S_BUF "$p" n
        data.array.get __TLS_S_BUF $((p + 1)) size
        if [ "$n" -eq 13 ] && [ "$size" -eq 10 ]; then end=$((p + 2))
        else
          __net_tls_findcrlf "$p" 1 || { TLS_ERROR='the connection closed inside the trailers'; return 1; }
          end=$__net_tls_at
        fi
        __net_tls_flush "$end" "$respf" || { TLS_ERROR="cannot write $respf"; return 1; }
        break
      fi
      # the size line, then the chunk and its CRLF straight to the file
      __net_tls_flush "$p" "$respf" || { TLS_ERROR="cannot write $respf"; return 1; }
      p=0
      __net_tls_stream $((size + 2)) "$respf" || rc=$?
      if [ "$rc" -ne 0 ]; then
        if [ "$rc" -eq 2 ]; then TLS_ERROR="cannot write $respf"; else TLS_ERROR='the connection closed inside a chunked body'; fi
        return 1
      fi
    done
  elif [ -n "$len" ]; then
    __net_tls_stream "$len" "$respf" || rc=$?
    if [ "$rc" -ne 0 ]; then
      if [ "$rc" -eq 2 ]; then TLS_ERROR="cannot write $respf"; else TLS_ERROR='the connection closed inside the body'; fi
      return 1
    fi
  else   # the body ends with the connection
    __net_tls_drain "$respf" || { TLS_ERROR="cannot write $respf"; return 1; }
    close=1
  fi
  [ "$close" -eq 1 ] || [ "$__TLS_S_EOF" -ne 0 ] || TLS_REUSABLE=1
  return 0
}

# __net_tls_readall   every application byte until the connection ends, onto __TLS_S_BUF
__net_tls_readall() { while __net_tls_fill; do :; done; }

# __net_tls_certificate_list BODY OUT   the certificates of a TLS 1.3 Certificate message (RFC 8446,
# 4.4.2: a context, then a list of entries, each a DER certificate and its extensions) into the array
# OUT, one DER certificate in hex per element, the leaf first.  Status 1 with TLS_ERROR when malformed.
__net_tls_certificate_list() {
  local _tcl_src=$1 _tcl_out=$2
  local _tcl_p _tcl_list _tcl_len _tcl_ext _tcl_hex _tcl_n _tcl_v
  data.array.local _tcl_body _tcl_cert
  data.array.slice "$_tcl_src" 0 '' _tcl_body || return 2
  data.array.length _tcl_body _tcl_n
  if [ "$_tcl_n" -lt 4 ]; then TLS_ERROR='truncated TLS Certificate message'; return 1; fi
  data.array.get _tcl_body 0 _tcl_v
  _tcl_p=$((1 + _tcl_v))
  if [ $((_tcl_p + 3)) -gt "$_tcl_n" ]; then TLS_ERROR='truncated TLS Certificate message'; return 1; fi
  data.array.get _tcl_body "$_tcl_p" _tcl_v
  _tcl_list=$((_tcl_v << 16))
  data.array.get _tcl_body $((_tcl_p + 1)) _tcl_v
  _tcl_list=$((_tcl_list | (_tcl_v << 8)))
  data.array.get _tcl_body $((_tcl_p + 2)) _tcl_v
  _tcl_list=$((_tcl_list | _tcl_v))
  _tcl_p=$((_tcl_p + 3))
  if [ $((_tcl_p + _tcl_list)) -ne "$_tcl_n" ] || [ "$_tcl_list" -le 0 ]; then
    TLS_ERROR='invalid TLS certificate list length'; return 1
  fi
  data.array.isarray "$_tcl_out" || data.array.global "$_tcl_out"   # an internal output: made here if new
  data.array.clear "$_tcl_out" || return 2
  while [ "$_tcl_p" -lt "$_tcl_n" ]; do
    if [ $((_tcl_p + 3)) -gt "$_tcl_n" ]; then
      TLS_ERROR='truncated certificate in TLS Certificate message'; return 1
    fi
    data.array.get _tcl_body "$_tcl_p" _tcl_v
    _tcl_len=$((_tcl_v << 16))
    data.array.get _tcl_body $((_tcl_p + 1)) _tcl_v
    _tcl_len=$((_tcl_len | (_tcl_v << 8)))
    data.array.get _tcl_body $((_tcl_p + 2)) _tcl_v
    _tcl_len=$((_tcl_len | _tcl_v))
    _tcl_p=$((_tcl_p + 3))
    if [ "$_tcl_len" -le 0 ] || [ $((_tcl_p + _tcl_len + 2)) -gt "$_tcl_n" ]; then
      TLS_ERROR='truncated certificate in TLS Certificate message'; return 1
    fi
    data.array.slice _tcl_body "$_tcl_p" "$_tcl_len" _tcl_cert || return 2
    _tcl_p=$((_tcl_p + _tcl_len))
    data.array.get _tcl_body "$_tcl_p" _tcl_v
    _tcl_ext=$((_tcl_v << 8))
    data.array.get _tcl_body $((_tcl_p + 1)) _tcl_v
    _tcl_ext=$((_tcl_ext | _tcl_v))
    _tcl_p=$((_tcl_p + 2))
    if [ $((_tcl_p + _tcl_ext)) -gt "$_tcl_n" ]; then
      TLS_ERROR='truncated certificate in TLS Certificate message'; return 1
    fi
    data.bytes.tohex _tcl_cert _tcl_hex || return 1
    data.array.append "$_tcl_out" "$_tcl_hex" || return 2
    _tcl_p=$((_tcl_p + _tcl_ext))
  done
}

# __net_tls_certificate_verify SCHEME TRANSCRIPT SIGNATURE LEAFMAP   check the server's CertificateVerify
# signature (RFC 8446, 4.4.3) with the leaf's key (LEAFMAP: crypto.x509.parse fields).  The signed
# content is 64 spaces, the context string, a 0 byte and the transcript hash, which is SHA-256 (the
# hash of the one cipher suite) whatever the signature scheme; the scheme says how it is hashed/signed.
__net_tls_certificate_verify() {
  local _tcv_scheme=$1 _tcv_trans=$2 _tcv_sig=$3 _tcv_leaf=$4
  local _tcv_type _tcv_h1 _tcv_h2 _tcv_s='TLS 1.3, server CertificateVerify' _tcv_i _tcv_v
  data.array.local _tcv_th _tcv_msg _tcv_dg _tcv_k1 _tcv_k2 _tcv_spaces _tcv_ctx
  data.map.get "$_tcv_leaf" key_type _tcv_type
  case $_tcv_scheme in
    2052|1025)
      if [ "$_tcv_type" != rsa ]; then
        TLS_ERROR="CertificateVerify scheme $_tcv_scheme does not fit the certificate's $_tcv_type key"; return 1
      fi
      data.map.get "$_tcv_leaf" rsa_n _tcv_h1; data.map.get "$_tcv_leaf" rsa_e _tcv_h2 ;;
    1027|1283)
      if [ "$_tcv_type" != ec ]; then
        TLS_ERROR="CertificateVerify scheme $_tcv_scheme does not fit the certificate's $_tcv_type key"; return 1
      fi
      data.map.get "$_tcv_leaf" ec_x _tcv_h1; data.map.get "$_tcv_leaf" ec_y _tcv_h2 ;;
    *)
      TLS_ERROR="unsupported TLS CertificateVerify signature scheme $_tcv_scheme"; return 1 ;;
  esac
  data.bytes.fromhex "$_tcv_h1" _tcv_k1 && data.bytes.fromhex "$_tcv_h2" _tcv_k2 || { TLS_ERROR='bad certificate key'; return 1; }
  crypto.hash.sha256.bytes "$_tcv_trans" _tcv_th || return 1
  data.array.repeat _tcv_spaces 64 32 || return 2
  data.bytes.fromstr "$_tcv_s" _tcv_ctx || return 1
  data.array.clear _tcv_msg || return 2
  data.array.concat _tcv_msg _tcv_spaces _tcv_ctx || return 2
  data.array.append _tcv_msg 0 || return 2
  data.array.concat _tcv_msg _tcv_th || return 2
  case $_tcv_scheme in
    2052) crypto.hash.sha256.bytes _tcv_msg _tcv_dg && crypto.sig.rsa_pss _tcv_k1 _tcv_k2 "$_tcv_sig" _tcv_dg ;;
    1025) crypto.hash.sha256.bytes _tcv_msg _tcv_dg && crypto.sig.rsa_pkcs1 _tcv_k1 _tcv_k2 "$_tcv_sig" _tcv_dg ;;
    1027) crypto.hash.sha256.bytes _tcv_msg _tcv_dg && crypto.sig.ecdsa _tcv_k1 _tcv_k2 "$_tcv_sig" _tcv_dg ;;
    1283) crypto.hash.sha384.bytes _tcv_msg _tcv_dg && crypto.sig.ecdsa _tcv_k1 _tcv_k2 "$_tcv_sig" _tcv_dg ;;
  esac || { TLS_ERROR='CertificateVerify signature failed'; return 1; }
}

# __net_tls_verify_impl [-s]   check the session's certificate chain for its SNI against its CA bundle,
# and the CertificateVerify signature; -s skips the chain (already checked: same chain as an earlier
# connection).  Status 0 at once for an insecure session.
__net_tls_verify_impl() {
  local skip=0 tls_started=0 _vi_v _vi_now
  [ "${1:-}" = -s ] && skip=1
  [ "${TLS_DEBUG:-0}" = 1 ] && { ext.time.now_sec tls_started || tls_started=; }
  [ "$__TLS_S_INSECURE" -eq 0 ] || return 0
  [ "$__TLS_S_VERIFIED" -eq 0 ] || return 0
  if [ -z "$__TLS_S_CA" ]; then
    TLS_ERROR='the shell TLS engine needs a CA bundle or insecure mode'; return 1
  fi
  data.array.local _vi_chain _vi_der
  data.map.local _vi_leaf
  __net_tls_certificate_list __TLS_S_CERT _vi_chain || return 1
  if [ "$skip" -eq 0 ]; then
    if ! crypto.x509.verify_chain "$__TLS_S_SNI" "$__TLS_S_CA" _vi_chain _vi_leaf; then
      TLS_ERROR="${X509_ERROR:-server certificate validation failed}"; return 1
    fi
    if [ "${TLS_DEBUG:-0}" = 1 ] && [ -n "$tls_started" ] && ext.time.now_sec _vi_now; then
      printf 'certificate chain verified after %ds\n' "$(( _vi_now - tls_started ))" >&2
    fi
  else
    # the chain was checked elsewhere (another connection, maybe another process): parse the leaf
    # here for the key the CertificateVerify signature is checked with
    data.array.get _vi_chain 0 _vi_v || _vi_v=
    if ! data.bytes.fromhex "$_vi_v" _vi_der || ! crypto.x509.parse _vi_der _vi_leaf; then
      TLS_ERROR="${X509_ERROR:-bad Certificate message}"; return 1
    fi
  fi
  __net_tls_certificate_verify "$__TLS_S_CVSCHEME" __TLS_S_CVTRANS __TLS_S_CVSIG _vi_leaf || return 1
  if [ "${TLS_DEBUG:-0}" = 1 ] && [ -n "$tls_started" ] && ext.time.now_sec _vi_now; then
    printf 'CertificateVerify accepted after %ds\n' "$(( _vi_now - tls_started ))" >&2
  fi
  __TLS_S_VERIFIED=1
  return 0
}

# __net_tls_close_impl   end the connection (a close_notify alert first, when it is still up)
__net_tls_close_impl() {
  [ "$__TLS_S_OPEN" -eq 1 ] || return 0
  if [ "$__TLS_S_EOF" -eq 0 ]; then
    data.array.local _tc_alert _tc_rec
    data.array.fill _tc_alert 1 0
    __net_tls_record_encrypt __TLS_S_CKEY __TLS_S_CIV "$__TLS_S_CSEQ" _tc_alert 21 _tc_rec
    __net_tls_sendbytes "$__TLS_S_FD" _tc_rec 2>/dev/null
  fi
  net.tcp.close "$__TLS_S_FD"
  __TLS_S_OPEN=0 __TLS_S_EOF=1 __TLS_S_FD=
  data.array.clear __TLS_S_BUF
  return 0
}

# The public functions: set +u around the work (the crypto code was written without it), and a
# fresh TLS_ERROR.  Restore nounset when the caller had it on.
__net_tls_wrap() {
  local old_opts=$- rc=0
  set +u
  TLS_ERROR=
  "$@" || rc=$?
  case $old_opts in *u*) set -u ;; esac
  return "$rc"
}

# net.tls.open HOST PORT SNI [CA_BUNDLE] [INSECURE] [PROXY]: see open
__net_tls_open() { [ $# -ge 3 ] || return 2; __net_tls_wrap __net_tls_open_impl "$1" "$2" "$3" "${4:-}" "${5:-0}" "${6:-}"; }
# net.tls.exchange REQUEST_FILE RESPONSE_FILE [HEAD]: see exchange
__net_tls_exchange() { [ $# -ge 2 ] || return 2; __net_tls_wrap __net_tls_exchange_impl "$1" "$2" "${3:-0}"; }
# net.tls.verify [-s]: see verify
__net_tls_verify() { __net_tls_wrap __net_tls_verify_impl "$@"; }
# net.tls.close: see close
__net_tls_close() { __net_tls_close_impl; }
# net.tls.isopen: see isopen
__net_tls_isopen() { [ "$__TLS_S_OPEN" -eq 1 ] && [ "$__TLS_S_EOF" -eq 0 ]; }
# __net_tls_detach   forget the connection without a word to the server: its two descriptors are closed
# in this process only.  For a subshell that runs net.tls.verify while its parent keeps the connection.
# Not net.tcp.close, as bash and zsh use: in sh that is net.tcp.helper.close -d, which ends the helper
# the parent's connection runs through and removes its FIFOs.  (This used to close nothing, on the
# belief that a dash subshell's `exec N<&-` closes the parent's descriptor too: it does not, since a
# subshell is a forked process; the parent lost its connection because the helper was ended.)
__net_tls_detach() {
  local _ntd_r _ntd_w _ntd_p _ntd_x
  if [ "$__TLS_S_OPEN" -eq 1 ] && __net_tcp_sh_parse "$__TLS_S_FD" _ntd_r _ntd_w _ntd_p _ntd_x; then
    io.fd.close "$_ntd_r" 2>/dev/null
    [ "$_ntd_w" = "$_ntd_r" ] || io.fd.close "$_ntd_w" 2>/dev/null
  fi
  __TLS_S_OPEN=0 __TLS_S_EOF=1 __TLS_S_FD=
  data.array.clear __TLS_S_BUF
  return 0
}
# __net_tls_chain OUTVAR   the session's certificate chain as one string, to compare connections
__net_tls_chain() {
  local _ntc_chain
  data.array.join __TLS_S_CERT ' ' _ntc_chain
  shlibs.retvar "$1" "$_ntc_chain"
}
