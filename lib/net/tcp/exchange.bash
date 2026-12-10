# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See exchange.  bash: /dev/tcp.  Without time limits the exchange runs here; with them, a coproc
# worker does it and writes CONNECTED, then DONE (or an error marker), which are read with read -t:
# the first against the connect timeout or the deadline, whichever is sooner, the second against the
# deadline.  A worker that misses its time is stopped with proc.stop -t (TERM to it and what it started, such as
# net.tcp.capture's time limit, then KILL after the grace, and waited for: a plain kill and wait would hang on a worker
# that did not end on TERM); the worker is otherwise waited for with proc.wait.
# Written for bash 4.3+: an older bash runs the portable default instead.
if shlibs.bashbefore 4 3; then return 1; fi

shlibs.base
shlibs.import net.tcp.open net.tcp.close net.tcp.sendfile net.tcp.capture proc.stop proc.wait

__net_tcp_exchange_worker() { # HOST PORT REQUEST_FILE RESPONSE_FILE DEADLINE_MS
    local fd worker_error=
    if ! net.tcp.open "$1" "$2" fd; then
        printf 'CONNECT_ERROR\n'
        return 1
    fi
    printf 'CONNECTED\n'
    if ! net.tcp.sendfile "$fd" "$3"; then
        net.tcp.close "$fd"
        printf 'EXCHANGE_ERROR\n'
        return 1
    fi
    if ! net.tcp.capture -d "$5" -e worker_error "$fd" "$4"; then
        net.tcp.close "$fd"
        [[ $worker_error == 'maximum time exceeded' ]] && printf 'MAX_TIME_ERROR\n' || printf 'EXCHANGE_ERROR\n'
        return 1
    fi
    net.tcp.close "$fd"
    printf 'DONE\n'
}

__net_tcp_exchange_stop() { # PID FD MESSAGE
    proc.stop -t "$1"
    local __net_tcp_ex_fd=$2
    exec {__net_tcp_ex_fd}<&-
    __net_tcp_exchange_fail "$3"
}

__net_tcp_exchange() {
    __net_tcp_exchange_opts "$@" || return 2
    shift "$__net_tcp_ex_shift"
    [[ $# -eq 4 ]] || return 2
    local host=$1 port=$2 req=$3 resp=$4 fd timeout_ms=-1 reason= marker worker_pid worker_fd rc=0
    if [[ -n $__net_tcp_ex_ct ]]; then
        timeout_ms=$__net_tcp_ex_ctms
        reason='connection timed out'
    fi
    if (( __net_tcp_ex_dl > 0 )); then
        __net_tcp_now_ms
        if (( timeout_ms < 0 || __net_tcp_ex_dl - __net_tcp_now < timeout_ms )); then
            timeout_ms=$(( __net_tcp_ex_dl - __net_tcp_now ))
            reason='maximum time exceeded'
        fi
    fi
    if [[ -z $__net_tcp_ex_ct ]] && (( __net_tcp_ex_dl == 0 )); then
        if ! net.tcp.open "$host" "$port" fd; then
            __net_tcp_exchange_fail "failed to connect to $host:$port"
            return
        fi
        if ! net.tcp.sendfile "$fd" "$req" 2>/dev/null; then
            net.tcp.close "$fd"
            __net_tcp_exchange_fail 'failed writing TCP request'
            return
        fi
        local cap_error=
        if ! net.tcp.capture -e cap_error "$fd" "$resp"; then
            net.tcp.close "$fd"
            __net_tcp_exchange_fail "$cap_error"
            return
        fi
        net.tcp.close "$fd"
        return 0
    fi
    (( timeout_ms > 0 )) || { __net_tcp_exchange_fail "$reason"; return; }
    coproc __NET_EXCHANGE_WORKER { __net_tcp_exchange_worker "$host" "$port" "$req" "$resp" "$__net_tcp_ex_dl"; }
    worker_pid=$__NET_EXCHANGE_WORKER_PID
    exec {worker_fd}<&"${__NET_EXCHANGE_WORKER[0]}"
    __net_tcp_ms_to_secs "$timeout_ms"
    if ! IFS= read -r -t "$__net_tcp_secs" -u "$worker_fd" marker; then
        __net_tcp_exchange_stop "$worker_pid" "$worker_fd" "$reason"
        return
    fi
    if [[ $marker != CONNECTED ]]; then
        proc.wait "$worker_pid" >/dev/null
        exec {worker_fd}<&-
        __net_tcp_exchange_fail "failed to connect to $host:$port"
        return
    fi
    if (( __net_tcp_ex_dl > 0 )); then
        __net_tcp_now_ms
        (( __net_tcp_ex_dl - __net_tcp_now > 0 )) || { __net_tcp_exchange_stop "$worker_pid" "$worker_fd" 'maximum time exceeded'; return; }
        __net_tcp_ms_to_secs $(( __net_tcp_ex_dl - __net_tcp_now ))
        if ! IFS= read -r -t "$__net_tcp_secs" -u "$worker_fd" marker; then
            __net_tcp_exchange_stop "$worker_pid" "$worker_fd" 'maximum time exceeded'
            return
        fi
    else
        IFS= read -r -u "$worker_fd" marker || marker=
    fi
    proc.wait "$worker_pid" rc || rc=1
    exec {worker_fd}<&-
    if [[ $marker != DONE || $rc -ne 0 ]]; then
        if [[ $marker == MAX_TIME_ERROR ]]; then
            __net_tcp_exchange_fail 'maximum time exceeded'
        else
            __net_tcp_exchange_fail 'failed while exchanging TCP data'
        fi
        return
    fi
    return 0
}
