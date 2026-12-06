shlibs.import ext.fs.mkdir ext.fs.remove

# See open.  dash has no /dev/tcp and no ztcp, so a connection is net.tcp.tool's program (nc, ncat or
# socat) run by net.tcp.helper.open -c, between two FIFOs and a supervisor.  One shell descriptor can only be one end of a
# pipe, so FDVAR holds "RFD WFD HELPERPID PREFIX" instead of a single number: RFD reads the helper's
# stdout, WFD writes its stdin, and PREFIX names the helper's FIFO files (the last field, so it may
# contain spaces).  The .sh variants of send, sendfile, sendbytes, recv, capture and close understand
# the handle; other shells keep their one numeric descriptor and are unaffected.
#
# The descriptors are io.fd.open's (3..9 in dash, probed in subshells); net.tcp.close ends the
# connection with net.tcp.helper.close -d.
#
# The files live in a directory of the connection's own, conn.XXXXXXXX (mode 700, made with mkdir, so
# two opens never share one), inside the library's private directory (fs.file.tmpdir shlibs-tcp, mode
# 700, removed at exit): PREFIX is DIR/c, and net.tcp.close removes DIR.  They used to be PREFIX.in,
# .out, .err, .child and .status beside a private directory, in $TMPDIR itself, where on a shared /tmp
# another user could put a symlink in the place of a file the supervisor writes with `>`.

shlibs.import net.tcp.tool net.tcp.helper.open net.tcp.helper.close cmd.mktemp fs.file.tmpdir str.isdigit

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
    str.isdigit "$__ntq_r" "$__ntq_w" "$__ntq_p" || return 2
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
    local __nto_dir= __nto_cmd= __nto_v __nto_own= __nto_base __nto_i=0
    if [ "${1-}" = -p ]; then
        [ $# -ge 2 ] && [ -n "$2" ] || return 2
        __nto_dir=$2
        shift 2
    fi
    [ $# -eq 3 ] || return 2
    shlibs.isvarname "$3" || return 2
    __nto_v=$3
    # A two-FIFO connection needs a connector that shuts its write side down cleanly on stdin EOF
    # (net.tcp.close drains): GNU nc resets instead, losing a server's last reply.  -H makes auto
    # prefer socat and ncat (ext.tcp.connect); an explicitly configured tool is still honoured.
    net.tcp.tool -H "$1" "$2" __nto_cmd || return 2
    if [ -z "$__nto_dir" ]; then
        if fs.file.tmpdir shlibs-tcp __nto_base; then
            # a random name, then mkdir, which fails when it is taken (a sibling subshell in dash draws
            # the same names: rand.rand's state is copied into it): try a few
            while [ "$__nto_i" -lt 5 ]; do
                if cmd.mktemp --var __nto_own -u -p "$__nto_base" conn.XXXXXXXX &&
                   ext.fs.mkdir -m 700 "$__nto_own" 2>/dev/null; then
                    break
                fi
                __nto_own=
                __nto_i=$((__nto_i + 1))
            done
        fi
        if [ -z "$__nto_own" ]; then
            TCP_ERROR='could not make a temporary directory'
            return 2
        fi
        __nto_dir=$__nto_own/c
    fi
    eval "set -- $__nto_cmd"
    if net.tcp.helper.open -c "$__nto_dir" "$__nto_v" "$@"; then
        return 0
    fi
    if [ -n "$__nto_own" ]; then
        ext.fs.remove -r "$__nto_own" 2>/dev/null
    else
        ext.fs.remove "$__nto_dir.in" "$__nto_dir.out" "$__nto_dir.err" "$__nto_dir.child" \
            "$__nto_dir.status" "$__nto_dir.status.t" 2>/dev/null
    fi
    return 1
}
