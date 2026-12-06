# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See close.  Under dash the argument is the connection handle returned by open.sh.  Close the write
# end first so a TLS close_notify already written reaches the helper, give it a moment to drain, then
# stop the supervisor and remove the FIFOs, and the connection's own directory when open.sh made it
# (PREFIX DIR/c, DIR conn.XXXXXXXX).  A prefix of the caller's (open.sh -p) is left in place.  A plain
# numeric descriptor (from another shell) is also accepted and simply closed.

shlibs.import net.tcp.open net.tcp.helper.close ext.fs.remove

__net_tcp_close() {
    local __ntc_r __ntc_w __ntc_p __ntc_x
    __net_tcp_sh_parse "$1" __ntc_r __ntc_w __ntc_p __ntc_x || return 2
    if [ "$__ntc_p" = 0 ]; then
        eval "exec $__ntc_r>&-" 2>/dev/null     # a plain descriptor from another shell
        return 0
    fi
    net.tcp.helper.close -d "$1"
    case $__ntc_x in
        */conn.*/c) ext.fs.remove -r "${__ntc_x%/c}" 2>/dev/null ;;
    esac
    return 0
}
