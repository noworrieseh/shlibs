shlibs.import ext.tcp.avail

# See available.  POSIX sh (/bin/dash): yes when a TCP connector is realistically available, since
# lib/net/tcp's sh open uses nc, ncat or socat to carry the TLS records.  Like the default file, this
# loads only ext.tcp.avail (no process, no TLS engine): net.http.client.fetch and net.http.requests ask before importing the engine.  The setting is the
# one net.tcp.tool reads (SHLIBS_CFG_net_tcp_tool: auto, or the name of one connector).
__net_tls_available() {
  case ${SHLIBS_CFG_net_tcp_tool:-auto} in
    auto) ext.tcp.avail ;;
    nc|ncat|socat) ext.tcp.avail -T "$SHLIBS_CFG_net_tcp_tool" ;;
    *) return 1 ;;
  esac
}
