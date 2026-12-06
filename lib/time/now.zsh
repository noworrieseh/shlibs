# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# zsh: the zsh/datetime module's $epochtime (seconds, nanoseconds) needs no process.
zmodload -F zsh/datetime p:epochtime 2>/dev/null

__time_now() {
    setopt localoptions noksharrays
    local __tn_v=$(( epochtime[1] * 1000000 + epochtime[2] / 1000 ))
    if [[ -n "$1" ]]; then
        # typeset aborts a non-interactive zsh on a bad name, so check it first
        shlibs.isvarname "$1" || return 2
        typeset -g "$1=$__tn_v"
    else
        printf '%s\n' "$__tn_v"
    fi
}
