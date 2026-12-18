# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# ksh93 returns 1, rather than 127, when wait is asked about a live process that is not its child.
shlibs.base

__proc_watchdog_wait() {
    local __pwW_p=${1%% *} __pwW_f
    is.digit "$__pwW_p" || return 2
    __pwW_f=${1#"$__pwW_p"}
    __pwW_f=${__pwW_f# }
    case $__pwW_f in *.sleep) __pwW_f=${__pwW_f%.sleep} ;; *) return 2 ;; esac

    # ksh93u+m's wait can block on a live process created in a subshell even though it is not this shell's job.
    # Check ownership first; if a signal interrupts a child's wait, retry only while it remains our live job.
    if kill -0 "$__pwW_p" 2>/dev/null && ! jobs -p "$__pwW_p" >/dev/null 2>&1; then return 2; fi
    while :; do
        wait "$__pwW_p" 2>/dev/null
        kill -0 "$__pwW_p" 2>/dev/null || break
        jobs -p "$__pwW_p" >/dev/null 2>&1 || return 2
    done
    [ -e "$__pwW_f" ] && return 0
    return 1
}
