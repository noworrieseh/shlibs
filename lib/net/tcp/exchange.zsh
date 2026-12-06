# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See exchange.  zsh: without time limits, ztcp (net.tcp.open) and io.fd.copyall; with them, nc as in the
# default.
shlibs.base
shlibs.import net.tcp.open net.tcp.close net.tcp.sendfile io.fd.copyall

__net_tcp_exchange() {
    __net_tcp_exchange_opts "$@" || return 2
    shift "$__net_tcp_ex_shift"
    [[ $# -eq 4 ]] || return 2
    if [[ -n $__net_tcp_ex_ct ]] || (( __net_tcp_ex_dl > 0 )); then
        __net_tcp_exchange_nc "$@"
        return
    fi
    local fd
    net.tcp.open "$1" "$2" fd || { __net_tcp_exchange_fail "failed to connect to $1:$2"; return; }
    if ! net.tcp.sendfile "$fd" "$3" 2>/dev/null; then
        net.tcp.close "$fd"
        __net_tcp_exchange_fail 'failed writing TCP request'
        return
    fi
    if ! io.fd.copyall "$fd" >"$4"; then
        net.tcp.close "$fd"
        __net_tcp_exchange_fail 'failed while exchanging TCP data'
        return
    fi
    net.tcp.close "$fd"
}
