# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# proc.wait for bash: the default (wait), with __proc_wait and __proc_wait_t replaced so that bash is never in `wait` for a
# child whose exit status it can lose there.
#
# bash 4.4 to 5.3 can lose a child's exit status in the `wait` builtin.  When a signal the script traps comes as the child
# ends, waitpid() in `wait` collects the child and bash leaves the builtin for the trap before it has recorded the status
# (CHECK_WAIT_INTR in waitchld, and trap_handler's longjmp, jobs.c and trap.c): the process is gone, and every later `wait`
# for it gives -1.  A child that signals its parent and ends at once loses its status about one time in ten on Linux.
# Outside `wait`, bash collects a child the moment it ends (its SIGCHLD handler) and keeps the status, which `wait` then
# gives at once.  So here `wait` blocks only when no signal is trapped, when nothing can cut it short.  With a signal
# trapped, and always with -t (the default's time limit is a trapped SIGUSR2), kill -0 is checked until bash has collected
# the child (__proc_wait_gone) and `wait` reads the kept status: no timer, no trap, no files of the default's.  A trapped
# signal then runs between checks, up to 160 ms after it came (the nap is a sleep process: see __proc_wait_gone).  bash
# 3.2 does not lose the status this way (its `wait` runs a trap without leaving, SIGINT aside), and is treated the same.
#
# __proc_wait_kind PID   how this shell can wait for PID: 0 ended (`wait` gives the status it kept, or 127, at once); 1 its
# own child, running, no signal trapped; 3 its own child, running, a signal trapped; 2 running and not this shell's child
# (not among its jobs, and still there: a subshell has none of its parent's), or no file for the list.  `jobs -p` and
# `trap -p` are written to a file in fs.file.tmpdir shlibs-proc (wait.PID.jobs, removed once read: one rm) and read
# with builtins.  Each entry of `trap -p` starts with `trap -- ` and its last line ends with the name (SIGUSR1 in bash,
# USR1 in bash's POSIX mode and ksh93; bash's POSIX mode also lists every signal it does not trap, as `trap -- - NAME`).
# EXIT, DEBUG, ERR, RETURN and KEYBD are not signals, and a signal ignored (`trap -- '' NAME`) or left alone
# (`trap -- - NAME`) cannot cut a wait short.  A line of a trap's body that starts with `trap -- ` splits that entry in
# two, and either half can count as a signal, which costs only the checks.
shlibs.import ext.proc.sleep ext.fs.remove
shlibs.base

__proc_wait_kind() {
    kill -0 "$1" 2>/dev/null || return 0
    local __pwk_d __pwk_f __pwk_l __pwk_t= __pwk_j= __pwk_s= __pwk_e= __pwk_v=
    fs.file.tmpdir shlibs-proc __pwk_d || return 2
    __pwk_f=$__pwk_d/wait.$1.jobs
    { jobs -p; trap -p; } >"$__pwk_f" 2>/dev/null || { ext.fs.remove "$__pwk_f" 2>/dev/null; return 2; }
    # the jobs (lines before the first trap entry), then each entry, judged when the next starts or the list ends: __pwk_e
    # its first line, __pwk_v its last line so far
    while :; do
        IFS= read -r __pwk_l || __pwk_l="trap -- "
        if [ -z "$__pwk_t" ]; then
            case $__pwk_l in
                "trap -- "*) __pwk_t=1 ;;
                "$1") __pwk_j=1; continue ;;
                *) continue ;;
            esac
        fi
        case $__pwk_l in
            "trap -- "*)
                if [ -n "$__pwk_e" ]; then
                    case $__pwk_e in
                        "trap -- '' ${__pwk_v##* }"|"trap -- - ${__pwk_v##* }") ;;
                        *) case ${__pwk_v##* } in EXIT|DEBUG|ERR|RETURN|KEYBD) ;; *) __pwk_s=1; break ;; esac ;;
                    esac
                fi
                [ "$__pwk_l" != "trap -- " ] || break
                __pwk_e=$__pwk_l ;;
        esac
        __pwk_v=$__pwk_l
    done <"$__pwk_f"
    ext.fs.remove "$__pwk_f" 2>/dev/null
    # not among the jobs: not this shell's child, or one bash collected (and dropped from its jobs) since kill -0
    if [ -z "$__pwk_j" ]; then kill -0 "$1" 2>/dev/null && return 2; return 0; fi
    [ -z "$__pwk_s" ] || return 3
    return 1
}

# __proc_wait_gone PID MS   check until bash has collected PID, its own child (kill -0 no longer finds it), for at most MS
# milliseconds (-1: no limit; 0: one look).  The checks start 10 ms apart and the gap doubles to 160 ms.  A child that
# ends is collected by bash's SIGCHLD handler.  One that ended while bash had set its SIGCHLD aside stays a zombie, which
# kill -0 finds for ever (an interrupted `wait` leaves it so); bash collects it, and keeps its status, when it waits for a
# foreground child.  So the nap is a process, ext.proc.sleep: bash collects such a zombie as it waits for it, and runs a
# trap after it.  time.sleep's `read -t` would not do: bash runs a trap inside it, and a trap that sleeps the same way
# (proc.gone) takes the time limit away from the outer read, which then waits for ever.  The first look is after an empty
# subshell, for the same zombie.  Status 0 collected; 1 the time ran out.
__proc_wait_gone() {
    local __pwg_ms=$2 __pwg_t=10 __pwg_s
    ( : )
    while :; do
        kill -0 "$1" 2>/dev/null || return 0
        [ "$__pwg_ms" != 0 ] || return 1
        if [ "$__pwg_ms" -gt 0 ]; then
            [ "$__pwg_t" -le "$__pwg_ms" ] || __pwg_t=$__pwg_ms
            __pwg_ms=$((__pwg_ms - __pwg_t))
        fi
        __proc_secs "$__pwg_t" __pwg_s
        ext.proc.sleep "$__pwg_s" 2>/dev/null
        [ "$__pwg_t" -ge 160 ] || __pwg_t=$((__pwg_t * 2))
        [ "$__pwg_t" -le 160 ] || __pwg_t=160
    done
}

# __proc_wait_kept PID [VAR]   the status bash kept for PID, which has ended (127 if it was not this shell's child), in VAR
# or printed.  This `wait` does not block; a trapped signal that comes during it makes it give 128+N instead (bash leaves
# the builtin for the trap, and keeps the status), so it is asked until two answers agree.
__proc_wait_kept() {
    local __pwp_a __pwp_b
    # 2>/dev/null: bash 3.2 reports a job killed by a signal on stderr when it is waited for
    wait "$1" 2>/dev/null; __pwp_b=$?
    while :; do
        __pwp_a=$__pwp_b
        wait "$1" 2>/dev/null; __pwp_b=$?
        [ "$__pwp_a" != "$__pwp_b" ] || break
    done
    shell.retvar "${2:-}" "$__pwp_b"
}

# proc.wait HANDLE [STATUSVAR], proc.wait -t SECONDS HANDLE [STATUSVAR]: as the default (see wait), by the steps above.
# Status 0 when the process has ended; 1 when the time ran out (-t: the process left running, STATUSVAR untouched); 2 for a
# bad argument, or a process that is running and is not this shell's child.
__proc_wait() {
    [ "${1-}" != -t ] || { shift; [ $# -ge 2 ] && [ $# -le 3 ] || return 2; __proc_wait_t "$@"; return; }
    [ $# -ge 1 ] && [ $# -le 2 ] || return 2
    local __pwt_p=${1%% *}
    case $__pwt_p in ''|0|*[!0123456789]*) return 2 ;; esac
    [ -z "${2:-}" ] || shlibs.isvarname "$2" || return 2
    __proc_wait_kind "$__pwt_p"
    case $? in
        1) wait "$__pwt_p" 2>/dev/null ;;
        2) return 2 ;;
        3) __proc_wait_gone "$__pwt_p" -1 ;;
    esac
    __proc_wait_kept "$__pwt_p" "${2:-}"
}

__proc_wait_t() {
    local __pwT_ms __pwT_p=${2%% *} __pwT_v=${3:-}
    __proc_ms "$1" __pwT_ms || return 2
    case $__pwT_p in ''|0|*[!0123456789]*) return 2 ;; esac
    [ -z "$__pwT_v" ] || shlibs.isvarname "$__pwT_v" || return 2
    __proc_wait_kind "$__pwT_p"
    case $? in
        1|3) __proc_wait_gone "$__pwT_p" "$__pwT_ms" || return 1 ;;
        2) return 2 ;;
    esac
    __proc_wait_kept "$__pwT_p" "$__pwT_v"
}
