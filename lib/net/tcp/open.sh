
# See open.  dash has no /dev/tcp and no ztcp, so a connection is net.tcp.tool's program (nc, ncat or
# socat) run by net.tcp.helper.open -c, between two FIFOs and a supervisor.  One shell descriptor can only be one end of a
# pipe, so FDVAR holds "RFD WFD HELPERPID PREFIX" instead of a single number: RFD reads the helper's
# stdout, WFD writes its stdin, and PREFIX names the helper's FIFO files (the last field, so it may
# contain spaces).  The .sh variants of send, sendfile, sendbytes, recv, capture and close understand
# the handle; other shells keep their one numeric descriptor and are unaffected.
#
# The descriptors are fs.fd.open's (3..9 in dash, probed in subshells); net.tcp.close ends the
# connection with net.tcp.helper.close -d.

shlibs.import net.tcp.tool net.tcp.helper.open net.tcp.helper.close cmd.mktemp fs.file.cleanup

# __net_tcp_sh_parse HANDLE RFDVAR WFDVAR PIDVAR PREFIXVAR
# Split a handle, or a plain numeric descriptor from another shell.  Status 2 for a bad handle or
# output name; the PREFIX is the rest of the string after the first three fields.
__net_tcp_sh_parse() {
    [ $# -eq 5 ] || return 2
    shlibs.isvarname "$2" "$3" "$4" "$5" || return 2
    # Use names distinct from the caller's output variables: its locals must not shadow them.
    local __ntq_h=$1 __ntq_r __ntq_w __ntq_p __ntq_rest
    case $__ntq_h in
        '') return 2 ;;
        *' '*) ;;       # a handle: validate its first three fields below
        *[!0123456789]*) return 2 ;;
        *) eval "$2=\$__ntq_h; $3=\$__ntq_h; $4=0; $5="; return 0 ;;
    esac
    __ntq_r=${__ntq_h%% *}
    __ntq_rest=${__ntq_h#* }
    __ntq_w=${__ntq_rest%% *}
    __ntq_rest=${__ntq_rest#* }
    __ntq_p=${__ntq_rest%% *}
    __ntq_rest=${__ntq_rest#* }
    case $__ntq_r in ''|*[!0123456789]*) return 2 ;; esac
    case $__ntq_w in ''|*[!0123456789]*) return 2 ;; esac
    case $__ntq_p in ''|*[!0123456789]*) return 2 ;; esac
    [ -n "$__ntq_rest" ] || return 2
    eval "$2=\$__ntq_r; $3=\$__ntq_w; $4=\$__ntq_p; $5=\$__ntq_rest"
}

__net_tcp_sh_rfd() {
    shlibs.isvarname "$2" || return 2
    local __ntw_out=$2
    set -- "$1" __ntp_r __ntp_w __ntp_p __ntp_x
    __net_tcp_sh_parse "$@" || return 2
    eval "$__ntw_out=\$__ntp_r"
}
__net_tcp_sh_wfd() {
    shlibs.isvarname "$2" || return 2
    local __ntw_out=$2
    set -- "$1" __ntp_r __ntp_w __ntp_p __ntp_x
    __net_tcp_sh_parse "$@" || return 2
    eval "$__ntw_out=\$__ntp_w"
}

__net_tcp_open() {
    local __nto_dir= __nto_cmd= __nto_v
    if [ "${1-}" = -p ]; then
        [ $# -ge 2 ] && [ -n "$2" ] || return 2
        __nto_dir=$2
        shift 2
    fi
    [ $# -eq 3 ] || return 2
    shlibs.isvarname "$3" || return 2
    __nto_v=$3
    # A two-FIFO connection needs a connector that shuts its write side down cleanly on stdin EOF
    # (net.tcp.close drains): GNU nc resets instead, losing a server's last reply.  With auto, prefer
    # ncat then socat; an explicitly configured tool is still honoured.
    local SHLIBS_CFG_net_tcp_tool=${SHLIBS_CFG_net_tcp_tool:-auto}
    if [ "$SHLIBS_CFG_net_tcp_tool" = auto ]; then
        if command -v ncat >/dev/null 2>&1; then
            SHLIBS_CFG_net_tcp_tool=ncat
        elif command -v socat >/dev/null 2>&1; then
            SHLIBS_CFG_net_tcp_tool=socat
        fi
    fi
    net.tcp.tool "$1" "$2" __nto_cmd || return 2
    if [ -z "$__nto_dir" ]; then
        if ! cmd.mktemp --var __nto_dir -u -p "${TMPDIR:-/tmp}" shlibs-tcp.XXXXXXXXXX ||
           ! mkdir -m 700 "$__nto_dir" 2>/dev/null; then
            TCP_ERROR='could not make a temporary directory'
            return 2
        fi
        fs.file.cleanup "$__nto_dir" "$__nto_dir.in" "$__nto_dir.out" \
            "$__nto_dir.err" "$__nto_dir.child" "$__nto_dir.status" 2>/dev/null
    fi
    eval "set -- $__nto_cmd"
    if net.tcp.helper.open -c "$__nto_dir" "$__nto_v" "$@"; then
        return 0
    fi
    rm -f "$__nto_dir.in" "$__nto_dir.out" "$__nto_dir.err" "$__nto_dir.child" "$__nto_dir.status" 2>/dev/null
    [ ! -d "$__nto_dir" ] || rm -rf "$__nto_dir" 2>/dev/null
    return 1
}
