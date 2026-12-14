# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# ksh93 returns 1, rather than 127, when wait is asked about a live process that is not its child.
shlibs.base

__proc_watchdog_wait() {
    local __pwW_p=${1%% *} __pwW_f __pwW_rc
    str.isdigit "$__pwW_p" || return 2
    __pwW_f=${1#"$__pwW_p"}
    __pwW_f=${__pwW_f# }
    case $__pwW_f in *.sleep) __pwW_f=${__pwW_f%.sleep} ;; *) return 2 ;; esac

    wait "$__pwW_p" 2>/dev/null
    __pwW_rc=$?
    # A live process means the non-child wait returned immediately (status 1); a child's wait blocks.
    kill -0 "$__pwW_p" 2>/dev/null && return 2
    [ -e "$__pwW_f" ] && return 0
    return 1
}
