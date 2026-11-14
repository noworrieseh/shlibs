
# See exchange.  zsh: without time limits, ztcp (net.open) and cmd.cat; with them, nc as in the
# default.
. "${SHLIBS_LIB}/net/exchange"
shlibs.import net.open net.close net.sendfile cmd.cat

__net_exchange() {
    __net_exchange_opts "$@" || return 2
    shift "$__net_ex_shift"
    [[ $# -eq 4 ]] || return 2
    if [[ -n $__net_ex_ct ]] || (( __net_ex_dl > 0 )); then
        __net_exchange_nc "$@"
        return
    fi
    local fd
    net.open "$1" "$2" fd || { __net_exchange_fail "failed to connect to $1:$2"; return; }
    if ! net.sendfile "$fd" "$3" 2>/dev/null; then
        net.close "$fd"
        __net_exchange_fail 'failed writing TCP request'
        return
    fi
    if ! cmd.cat <&"$fd" >"$4"; then
        net.close "$fd"
        __net_exchange_fail 'failed while exchanging TCP data'
        return
    fi
    net.close "$fd"
}
