
# See capture.  The options, watchdog and error messages are the portable default's; only the
# descriptor handling differs under dash, where the argument is the handle from open.sh.  The deadline
# path execs cat so the watchdog kills the real reader, not a shell waiting for it.

shlibs.import net.tcp.open ext.fs.cat

. "${SHLIBS_LIB}/net/tcp/capture"

__net_tcp_capture_run() { # RFD FILE
    ext.fs.cat -x - <&"$1" >"$2"
}

__net_tcp_capture() {
    __net_tcp_capture_opts "$@" || return 2
    shift "$__net_tcp_cap_shift"
    [ $# -eq 2 ] || return 2
    local __ntc_r
    __net_tcp_sh_rfd "$1" __ntc_r || return 2
    : >"$2" || return 1
    if [ "$__net_tcp_cap_dl" -eq 0 ]; then
        cmd.cat <&"$__ntc_r" >"$2" || __net_tcp_capture_fail 'socket read failed'
        return
    fi
    __net_tcp_now_ms
    __net_tcp_limited $((__net_tcp_cap_dl - __net_tcp_now)) __net_tcp_capture_run "$__ntc_r" "$2"
    case $? in
        0) return 0 ;;
        124) __net_tcp_capture_fail 'maximum time exceeded' ;;
        *) __net_tcp_capture_fail 'socket read failed' ;;
    esac
}
