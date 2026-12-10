# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See fraction.  sleep is a ksh93 builtin (which takes fractions): the program is asked, found on PATH with
# whence -p, as sleep.ksh and the watchdogs' sh run it.
__ext_tool_sleep_fraction() {
    local __etsf_p
    if [ -z "${__ext_tool_sleep_frac:-}" ]; then
        __etsf_p=$(whence -p sleep) && [ -n "$__etsf_p" ] || return 1
        if "$__etsf_p" 0.001 >/dev/null 2>&1; then __ext_tool_sleep_frac=1; else __ext_tool_sleep_frac=0; fi
    fi
    [ "$__ext_tool_sleep_frac" = 1 ]
}
