# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import shell.retvar

# See open.  bash 4.1+: exec {fd}<>/dev/tcp/HOST/PORT lets the shell pick the descriptor.  An older
# bash has /dev/tcp but not exec {fd}<>: there the first descriptor from 10 to 255 that is not open
# (a redirection to it fails) is used.
if shlibs.bashbefore 4 3; then
    __net_tcp_open() {
        [[ ${1-} != -p ]] || { [[ $# -ge 2 ]] || return 2; shift 2; }   # (PREFIX: the sh helper's files)
        [[ $# -eq 3 ]] || return 2
        shlibs.isvarname "$3" || return 2
        local __net_tcp_open_fd=10
        while (( __net_tcp_open_fd < 256 )); do
            if ! { true >&"$__net_tcp_open_fd"; } 2>/dev/null && ! { true <&"$__net_tcp_open_fd"; } 2>/dev/null; then
                { eval "exec $__net_tcp_open_fd<>\"/dev/tcp/\$1/\$2\""; } 2>/dev/null || return 1
                shell.retvar "$3" "$__net_tcp_open_fd"
                return
            fi
            __net_tcp_open_fd=$((__net_tcp_open_fd + 1))
        done
        return 1
    }
else
    __net_tcp_open() {
        [[ ${1-} != -p ]] || { [[ $# -ge 2 ]] || return 2; shift 2; }   # (PREFIX: the sh helper's files)
        [[ $# -eq 3 ]] || return 2
        shlibs.isvarname "$3" || return 2
        local __net_tcp_open_fd
        { exec {__net_tcp_open_fd}<>"/dev/tcp/$1/$2"; } 2>/dev/null || return 1
        shell.retvar "$3" "$__net_tcp_open_fd"
    }
fi
