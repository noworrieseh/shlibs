
# See available.  POSIX sh (/bin/dash): yes when a TCP connector is realistically available, since
# lib/net/tcp's sh open uses nc, ncat or socat to carry the TLS records.  Like the default file, this
# loads nothing: net.http.client.fetch and net.http.requests ask before importing the engine.  The setting is the
# one net.tcp.tool reads (SHLIBS_CFG_net_tcp_tool: auto, or the name of one connector).
__net_tls_available() {
  case ${SHLIBS_CFG_net_tcp_tool:-auto} in
    auto)
      command -v nc >/dev/null 2>&1 && return 0
      command -v ncat >/dev/null 2>&1 && return 0
      command -v socat >/dev/null 2>&1 && return 0
      return 1 ;;
    nc|ncat|socat)
      command -v "$SHLIBS_CFG_net_tcp_tool" >/dev/null 2>&1 ;;
    *)
      return 1 ;;
  esac
}
