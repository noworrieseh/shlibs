# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.base dash

# See session.dash, the POSIX client that ksh93 runs, on lib/crypto's ksh files (exact below 2^53).  Its
# transport is sh's connector helper; ksh93's is its own /dev/tcp (lib/net/tcp/*.ksh), where a handle is
# one descriptor, 10 or above, as in bash.  So the three functions that take a helper handle apart are
# replaced: a record is written to the descriptor in a forked subshell, which a closed peer's SIGPIPE
# ends (as in net/tcp/write.ksh: ksh93 ignores a trap of PIPE there and reports success), descriptors never need
# moving off 4 and 5, and detach closes the descriptor, in a forked subshell when called from one (a
# virtual subshell's close would close the parent's descriptor).  __net_tls_rfd and __net_tls_sendwords are the
# same two steps for the word lists that fillw and send_words read and write.
__net_tls_sendbytes() {
  ( ulimit -t unlimited 2>/dev/null; data.bytes.write "$2" ) >&"$1" 2>/dev/null || return 1
}

__net_tls_rfd() {
  shell.retvar "$2" "$1"
}
__net_tls_sendwords() {
  ( ulimit -t unlimited 2>/dev/null; __net_tls_putwords "$2" ) >&"$1" 2>/dev/null || return 1
}
__net_tls_sh_remap() {
  [ $# -eq 2 ] || return 2
  is.varname "$2" || return 2
  shell.retvar "$2" "$1"
}

__net_tls_detach() {
  if [ "$__TLS_S_OPEN" -eq 1 ] && [ -n "$__TLS_S_FD" ]; then
    [ "${.sh.subshell:-0}" -eq 0 ] || ulimit -t unlimited 2>/dev/null
    io.fd.close "$__TLS_S_FD" 2>/dev/null
  fi
  __TLS_S_OPEN=0 __TLS_S_EOF=1 __TLS_S_FD=
  data.array.clear __TLS_S_BUF
  return 0
}
