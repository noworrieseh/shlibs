# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# ksh93 can block in wait for a live process that is not a job of this shell.
shlibs.base

__proc_watchdog_stop() {
    local __pwT_p=${1%% *} __pwT_f __pwT_s= __pwT_job=
    is.digit "$__pwT_p" || return 2
    __pwT_f=${1#"$__pwT_p"}
    __pwT_f=${__pwT_f# }
    jobs -p "$__pwT_p" >/dev/null 2>&1 && __pwT_job=1
    kill -9 "$__pwT_p" 2>/dev/null
    [ -z "$__pwT_job" ] || wait "$__pwT_p" 2>/dev/null
    if [ -n "$__pwT_f" ] && [ -f "$__pwT_f" ]; then
        IFS= read -r __pwT_s <"$__pwT_f" 2>/dev/null
        case $__pwT_s in ''|*[!0123456789]*) ;; *) kill "$__pwT_s" 2>/dev/null ;; esac
        ext.fs.remove "$__pwT_f"
    fi
    return 0
}
