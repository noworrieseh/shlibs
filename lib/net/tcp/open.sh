
# See open.  dash has no /dev/tcp and no ztcp, so a connection is made with net.tcp.tool (nc, ncat or
# socat) between two FIFOs and a small supervisor.  One shell descriptor can only be one end of a
# pipe, so FDVAR holds "RFD WFD HELPERPID PREFIX" instead of a single number: RFD reads the helper's
# stdout, WFD writes its stdin, and PREFIX names the helper's FIFO files (the last field, so it may
# contain spaces).  The .sh variants of send, sendfile, sendbytes, recv, capture and close understand
# the handle; other shells keep their one numeric descriptor and are unaffected.
#
# Descriptors are chosen from 3..9 because dash's exec rejects higher ones, and probed in a subshell
# because a failed redirection in a compound condition would end the script.

shlibs.import net.tcp.tool net.tcp.sleepsecs cmd.mktemp fs.file.cleanup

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

# __net_tcp_sh_fdopen FILE MODE VAR   open FILE for reading (r) or writing (w) in the first free
# descriptor (3..9), and name it in VAR.
__net_tcp_sh_fdopen() {
    [ $# -eq 3 ] || return 2
    shlibs.isvarname "$3" || return 2
    case $2 in r|w) ;; *) return 2 ;; esac
    local __nto_file=$1 __nto_mode=$2 __nto_n=3
    while [ "$__nto_n" -lt 10 ]; do
        if ! ( true >&"$__nto_n" ) 2>/dev/null && ! ( true <&"$__nto_n" ) 2>/dev/null; then
            if [ "$__nto_mode" = r ]; then
                { eval "exec $__nto_n<\"\$__nto_file\""; } 2>/dev/null || return 1
            else
                { eval "exec $__nto_n>\"\$__nto_file\""; } 2>/dev/null || return 1
            fi
            eval "$3=\$__nto_n"
            return 0
        fi
        __nto_n=$((__nto_n + 1))
    done
    return 1
}

# __net_tcp_sh_closefds HANDLE   close the two descriptors without killing the helper.  A background
# verifier uses this in its subshell: the parent still owns the same pipe fds and helper.
__net_tcp_sh_closefds() {
    local __ntc_r __ntc_w __ntc_p __ntc_x
    __net_tcp_sh_parse "$1" __ntc_r __ntc_w __ntc_p __ntc_x || return 2
    eval "exec $__ntc_r<&-" 2>/dev/null
    eval "exec $__ntc_w>&-" 2>/dev/null
    return 0
}

# __net_tcp_sh_cleanup PREFIX   remove the directory and every sibling file made for a connection.
# The FIFOs are named PREFIX.in and PREFIX.out, not files inside the directory, so all of them have
# to go: leaving them makes a later open with the same random name fail at mkfifo.
__net_tcp_sh_cleanup() {
    rm -rf "$1" "$1.in" "$1.out" "$1.err" "$1.child" "$1.status" 2>/dev/null
}

# __net_tcp_sh_helper PREFIX COMMAND...  run COMMAND between PREFIX.in and PREFIX.out.  The supervisor
# also ends it when this shell exits, which is what keeps a forgotten connection from living on.
__net_tcp_sh_helper() {
    local __nth_d=$1
    shift
    (
        exec sh -c 'd=$1 p=$2; shift 2
            "$@" <"$d.in" >"$d.out" 2>"$d.err" &
            n=$!
            printf "%s\n" "$n" >"$d.child"
            # Watch the parent in a second background shell.  The supervisor itself waits for the
            # connector, so a connector that has exited (a refused port) is reaped at once instead of
            # leaving a zombie that kill -0 would keep reporting as alive.
            (
                while kill -0 "$p" 2>/dev/null; do sleep 2 & wait $!; done
                kill "$n" 2>/dev/null
            ) &
            w=$!
            trap "kill \$n \$w 2>/dev/null; exit 0" TERM
            wait "$n"
            rc=$?
            printf "%s\\n" "$rc" >"$d.status"
            kill "$w" 2>/dev/null
            exit $rc' shlibs-tcp-helper "$__nth_d" "$$" "$@"
    ) </dev/null >/dev/null 2>&1 &
}

__net_tcp_sh_fail() { # PREFIX PID RFD WFD
    [ -z "$3" ] || eval "exec $3<&-" 2>/dev/null
    [ -z "$4" ] || eval "exec $4>&-" 2>/dev/null
    [ "${2:-0}" = 0 ] || { kill "$2" 2>/dev/null; wait "$2" 2>/dev/null; }
    __net_tcp_sh_cleanup "$1"
    return 1
}

# __net_tcp_sh_open_at HOST PORT PREFIX FDVAR   the work of open.sh in a directory the caller owns.
# lib/net/requests passes one of its slot prefixes, so the PREFIX in the handle is the same one its
# connection record already uses for time limits and slot reuse.  The directory must exist.
__net_tcp_sh_open_at() {
    [ $# -eq 4 ] || return 2
    shlibs.isvarname "$4" || return 2
    local __ntoa_host=$1 __ntoa_port=$2 __ntoa_dir=$3 __ntoa_dst=$4 __ntoa_cmd=
    local __ntoa_r= __ntoa_w= __ntoa_pid=0 __ntoa_s __ntoa_child= __ntoa_status= __ntoa_ok=0
    # A two-FIFO connection needs a connector that shuts its write side down cleanly on stdin EOF:
    # GNU nc resets instead, losing a server's last reply.  With auto, prefer ncat then socat; an
    # explicitly configured tool is still honoured.
    local SHLIBS_CFG_net_tcp_tool=${SHLIBS_CFG_net_tcp_tool:-auto}
    if [ "$SHLIBS_CFG_net_tcp_tool" = auto ]; then
        if command -v ncat >/dev/null 2>&1; then
            SHLIBS_CFG_net_tcp_tool=ncat
        elif command -v socat >/dev/null 2>&1; then
            SHLIBS_CFG_net_tcp_tool=socat
        fi
    fi
    net.tcp.tool "$__ntoa_host" "$__ntoa_port" __ntoa_cmd || return 2
    if ! mkfifo "$__ntoa_dir.in" "$__ntoa_dir.out" 2>/dev/null || ! : >"$__ntoa_dir.err"; then
        TCP_ERROR='could not create a FIFO'
        __net_tcp_sh_cleanup "$__ntoa_dir"
        return 2
    fi
    eval "set -- $__ntoa_cmd"
    __net_tcp_sh_helper "$__ntoa_dir" "$@"
    __ntoa_pid=$!
    # The helper opens .in for reading first and then .out for writing; both block until we take the
    # other end, so open them in that same order here.
    __net_tcp_sh_fdopen "$__ntoa_dir.in" w __ntoa_w || { __net_tcp_sh_fail "$__ntoa_dir" "$__ntoa_pid" '' ''; return 2; }
    __net_tcp_sh_fdopen "$__ntoa_dir.out" r __ntoa_r || { __net_tcp_sh_fail "$__ntoa_dir" "$__ntoa_pid" '' "$__ntoa_w"; return 2; }
    # Distinguish a refused connection from one that was made and closed at once (a test fixture can
    # do that before this probe runs).  The supervisor records the connector's exit status: nonzero is
    # a refusal, zero is a connection that has already closed and whose data is still in the FIFO.
    # Wait a short, fixed interval first: a connector that is about to fail is still alive if probed
    # immediately.  A live connector after that interval means the connection is good.
    __net_tcp_sleepsecs 0.03 __ntoa_s
    sleep "$__ntoa_s" 2>/dev/null
    IFS= read -r __ntoa_child <"$__ntoa_dir.child" 2>/dev/null || __ntoa_child=
    if [ -f "$__ntoa_dir.status" ]; then
        IFS= read -r __ntoa_status <"$__ntoa_dir.status" 2>/dev/null || __ntoa_status=
        [ "$__ntoa_status" = 0 ] && __ntoa_ok=1
    elif [ -n "$__ntoa_child" ] && kill -0 "$__ntoa_child" 2>/dev/null; then
        __ntoa_ok=1
    fi
    if [ "$__ntoa_ok" -eq 0 ]; then
        __net_tcp_sh_fail "$__ntoa_dir" "$__ntoa_pid" "$__ntoa_r" "$__ntoa_w"
        return 1
    fi
    eval "$__ntoa_dst=\"\$__ntoa_r \$__ntoa_w \$__ntoa_pid \$__ntoa_dir\""
    return 0
}

__net_tcp_open() {
    [ $# -eq 3 ] || return 2
    shlibs.isvarname "$3" || return 2
    local __nto_dir=
    if ! cmd.mktemp --var __nto_dir -u -p "${TMPDIR:-/tmp}" shlibs-tcp.XXXXXXXXXX ||
       ! mkdir -m 700 "$__nto_dir" 2>/dev/null; then
        TCP_ERROR='could not make a temporary directory'
        return 2
    fi
    fs.file.cleanup "$__nto_dir" "$__nto_dir.in" "$__nto_dir.out" \
        "$__nto_dir.err" "$__nto_dir.child" "$__nto_dir.status" 2>/dev/null
    __net_tcp_sh_open_at "$1" "$2" "$__nto_dir" "$3"
}
