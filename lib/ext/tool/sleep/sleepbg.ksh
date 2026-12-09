# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See sleepbg.  sleep is a ksh93 builtin, so `sleep SECONDS &` is a ksh subshell running it, and $! is that
# subshell's id, not a sleep's: the program is started by its path (whence -p, no process), and $! is its own.
__ext_tool_sleep_sleepbg() {
    [ $# -eq 2 ] || return 2
    local __etsb_p
    __etsb_p=$(whence -p sleep) && [ -n "$__etsb_p" ] || return 1
    "$__etsb_p" "$1" &
    eval "$2=\$!"
}
