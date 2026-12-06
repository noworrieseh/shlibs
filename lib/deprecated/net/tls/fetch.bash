# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import ext.fs.remove ext.fs.move

# See fetch.  bash (3.2 and later): net.tls.open, the request, every byte until the server closes, net.tls.close, then
# net.tls.verify (after the connection is closed: the shell-code signature checks take longer than servers
# wait; see DESIGN.md).  RESPONSE_FILE is written only when the check passes: the
# response is streamed to RESPONSE_FILE.part.PID (mode 600) and moved into place after it.  TLS_DEBUG=1 prints
# timings to stderr.

shlibs.import net.tls.session

TLS_VERSION=1.0

__net_tls_fetch_impl() { # HOST PORT SNI REQUEST_FILE RESPONSE_FILE CA_BUNDLE INSECURE
  local reqfile=$4 respfile=$5 part
  # the response goes to a file of its own next to RESPONSE_FILE as it comes (IO.md 7.1), readable only
  # by the user, and replaces RESPONSE_FILE only after the check; every failure removes it
  part="$respfile.part.$$"
  ( umask 077; : >"$part" ) 2>/dev/null || { TLS_ERROR="cannot write $respfile"; return 1; }
  __net_tls_open_impl "$1" "$2" "$3" "$6" "$7" || { ext.fs.remove "$part"; return 1; }
  __net_tls_sendfile "$reqfile" || { __net_tls_close_impl; ext.fs.remove "$part"; return 1; }
  __net_tls_drain "$part" || { TLS_ERROR="cannot write $respfile"; __net_tls_close_impl; ext.fs.remove "$part"; return 1; }
  __net_tls_close_impl
  __net_tls_verify_impl || { ext.fs.remove "$part"; return 1; }
  ext.fs.move "$part" "$respfile" 2>/dev/null || { ext.fs.remove "$part"; TLS_ERROR="cannot write $respfile"; return 1; }
}

# net.tls.fetch HOST PORT SNI REQUEST_FILE RESPONSE_FILE [CA_BUNDLE] [INSECURE]: see fetch.
__net_tls_fetch() {
  [[ $# -ge 5 ]] || return 2
  __net_tls_wrap __net_tls_fetch_impl "$1" "$2" "$3" "$4" "$5" "${6:-}" "${7:-0}"
}
