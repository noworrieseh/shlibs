# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# proc.sem.run for ksh93: keep the stdin copy, but put its redirections inside the subshell.  With redirections on the
# background subshell itself ksh93 93u+m can keep the subshell as the job after __proc_start_run execs CMD, so the holder
# record names the wrapper instead of CMD.
shlibs.base

__proc_sem_bg() {
    local __psb_n=3
    while [ "$__psb_n" -le 9 ]; do
        eval "true 2>/dev/null >&$__psb_n" || break
        __psb_n=$((__psb_n + 1))
    done
    if [ "$__psb_n" -gt 9 ]; then
        ( exec </dev/null; __proc_start_run "$@" ) &
        return 0
    fi
    eval "exec $__psb_n<&0"
    eval "( exec <&$__psb_n; exec $__psb_n<&-; __proc_start_run \"\$@\" ) &"
    eval "exec $__psb_n<&-"
}
