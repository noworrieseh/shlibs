# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See capture.  The options, watchdog, reader and error messages are the portable default's; only the
# descriptor handling differs under dash, where the argument is the handle from open.sh.

shlibs.import net.tcp.open

shlibs.base

__net_tcp_capture() {
    __net_tcp_capture_opts "$@" || return 2
    shift "$__net_tcp_cap_shift"
    [ $# -eq 2 ] || return 2
    local __ntc_r
    __net_tcp_sh_rfd "$1" __ntc_r || return 2
    : >"$2" || return 1
    if [ "$__net_tcp_cap_dl" -eq 0 ]; then
        io.fd.copyall "$__ntc_r" >"$2" || __net_tcp_capture_fail 'socket read failed'
        return
    fi
    __net_tcp_now_ms
    __net_tcp_ms_to_secs $((__net_tcp_cap_dl - __net_tcp_now))
    proc.limit "$__net_tcp_secs" __net_tcp_capture_run "$__ntc_r" "$2"
    case $? in
        0) return 0 ;;
        124) __net_tcp_capture_fail 'maximum time exceeded' ;;
        *) __net_tcp_capture_fail 'socket read failed' ;;
    esac
}
