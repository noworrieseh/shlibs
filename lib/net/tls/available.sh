# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import ext.tcp.avail

# See available.  POSIX sh (/bin/dash): yes when a TCP connector is realistically available, since
# lib/net/tcp's sh open uses nc, ncat or socat to carry the TLS records.  Like the default file, this
# loads only ext.tcp.avail (no process, no TLS engine): net.http.client.fetch and net.http.requests ask before importing the engine.  The setting is the
# one net.tcp.tool reads (SHLIBS_CFG_net_tcp_tool: auto, or the name of one connector); an explicit
# connector replaces ext.tcp.connect for this check, as it does for net.tcp.tool.
__net_tls_available() {
  local SHLIBS_CFG_ext_tcp_connect=$SHLIBS_CFG_ext_tcp_connect
  case ${SHLIBS_CFG_net_tcp_tool:-auto} in
    auto) ;;
    nc|ncat|socat) SHLIBS_CFG_ext_tcp_connect=$SHLIBS_CFG_net_tcp_tool ;;
    *) return 1 ;;
  esac
  ext.tcp.avail
}
