
# See close.  Under dash the argument is the connection handle returned by open.sh.  Close the write
# end first so a TLS close_notify already written reaches the helper, give it a moment to drain, then
# stop the supervisor and remove the FIFOs.  A plain numeric descriptor (from another shell) is also
# accepted and simply closed.

shlibs.import net.tcp.open net.tcp.sleepsecs

__net_tcp_close() {
    local __ntc_r __ntc_w __ntc_p __ntc_x __ntc_s __ntc_i
    __net_tcp_sh_parse "$1" __ntc_r __ntc_w __ntc_p __ntc_x || return 2
    eval "exec $__ntc_w>&-" 2>/dev/null
    [ -z "$__ntc_p" ] || {
        # Half-close the connection and let the connector finish on its own: a server that was waiting
        # for EOF needs time to write its reply (and, in the tests, its capture file).  The status file
        # appears when the connector exits; bound the wait for a keep-alive peer that never closes.
        __net_tcp_sleepsecs 0.01 __ntc_s
        __ntc_i=0
        while [ "$__ntc_i" -lt 20 ] && [ ! -f "$__ntc_x.status" ]; do
            sleep "$__ntc_s" 2>/dev/null
            __ntc_i=$((__ntc_i + 1))
        done
    }
    eval "exec $__ntc_r<&-" 2>/dev/null
    [ -z "$__ntc_p" ] || {
        kill "$__ntc_p" 2>/dev/null
        wait "$__ntc_p" 2>/dev/null
        __net_tcp_sh_cleanup "$__ntc_x"
    }
    return 0
}
