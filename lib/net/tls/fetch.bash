
# See fetch.  bash 4.3+: net.tls.open, the request, every byte until the server closes, net.tls.close, then
# net.tls.verify (after the connection is closed: the pure-bash signature checks take longer than servers
# wait; see DESIGN.md).  RESPONSE_FILE is written only when the check passes.  TLS_DEBUG=1 prints
# timings to stderr.  Written for bash 4.3+: an older bash runs the portable default instead.
#if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/net/tls/fetch"; return; fi
if shlibs.bashbefore 4 3; then return 1; fi

shlibs.import net.tls.session data.bytes.read data.bytes.write data.array.local data.array.concat

TLS_VERSION=1.0

__net_tls_fetch_impl() { # HOST PORT SNI REQUEST_FILE RESPONSE_FILE CA_BUNDLE INSECURE
  local reqfile=$4 respfile=$5
  data.array.local req response
  data.bytes.read "$reqfile" req || { TLS_ERROR="cannot read $reqfile"; return 1; }
  __net_tls_open_impl "$1" "$2" "$3" "$6" "$7" || return 1
  __net_tls_send_impl req || { __net_tls_close_impl; return 1; }
  __net_tls_readall
  data.array.concat response __TLS_S_BUF || return 1
  __net_tls_close_impl
  __net_tls_verify_impl || return 1
  data.bytes.write response >"$respfile"
}

# net.tls.fetch HOST PORT SNI REQUEST_FILE RESPONSE_FILE [CA_BUNDLE] [INSECURE]: see fetch.
__net_tls_fetch() {
  [[ $# -ge 5 ]] || return 2
  __net_tls_wrap __net_tls_fetch_impl "$1" "$2" "$3" "$4" "$5" "${6:-}" "${7:-0}"
}
