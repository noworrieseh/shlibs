shlibs.import str.isdigit

# See capture.  bash: the original bash_net.sh loop, read -t with the time that is left (bash reports
# a timeout as a status above 128).
# Written for bash 4.3+: an older bash runs the portable default instead.
#if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/net/tcp/capture"; return; fi
if shlibs.bashbefore 4 3; then return 1; fi

. "${SHLIBS_LIB}/net/tcp/capture"

__net_tcp_capture() {
    __net_tcp_capture_opts "$@" || return 2
    shift "$__net_tcp_cap_shift"
    [[ $# -eq 2 ]] || return 2
    str.isdigit "$1" || return 2
    local LC_ALL=C __net_tcp_cap_c= __net_tcp_cap_rc __net_tcp_cap_left
    : >"$2" || return 1
    while :; do
        if (( __net_tcp_cap_dl > 0 )); then
            __net_tcp_now_ms
            __net_tcp_cap_left=$(( __net_tcp_cap_dl - __net_tcp_now ))
            (( __net_tcp_cap_left > 0 )) || { __net_tcp_capture_fail 'maximum time exceeded'; return; }
            __net_tcp_ms_to_secs "$__net_tcp_cap_left"
            IFS= read -r -d '' -t "$__net_tcp_secs" -u "$1" __net_tcp_cap_c
            __net_tcp_cap_rc=$?
            if (( __net_tcp_cap_rc > 128 )); then
                printf '%s' "$__net_tcp_cap_c" >>"$2"
                __net_tcp_capture_fail 'maximum time exceeded'
                return
            fi
        else
            IFS= read -r -d '' -u "$1" __net_tcp_cap_c
            __net_tcp_cap_rc=$?
        fi
        if (( __net_tcp_cap_rc == 0 )); then
            printf '%s\0' "$__net_tcp_cap_c" >>"$2" || return 1
        else
            printf '%s' "$__net_tcp_cap_c" >>"$2" || return 1
            (( __net_tcp_cap_rc == 1 )) && return 0
            __net_tcp_capture_fail 'socket read failed'
            return
        fi
    done
}
