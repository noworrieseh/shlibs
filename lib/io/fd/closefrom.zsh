# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import str.isdigit

# See closefrom.  zsh reads `exec 10>&-` as a command named 10 (the exec fails and a subshell would end
# there), so descriptors above 9 are closed with exec {var}>&-.  zsh refuses to close its own ("file
# descriptor N used by shell, not closed": status 1, nothing else happens), and the glob's directory
# descriptor is gone by the time it is reached: both errors are thrown away.  POSIX_BUILTINS would make
# such an error end the shell, so it is off here (localoptions puts it back).
__io_fd_closefrom() {
    setopt localoptions noposixbuiltins glob
    [ $# -eq 1 ] && str.isdigit "$1" && [ "$1" -ge 3 ] || return 2
    local __io_fd_f __io_fd_n
    for __io_fd_f in /dev/fd/*; do
        __io_fd_n=${__io_fd_f##*/}
        case $__io_fd_n in ''|*[!0123456789]*) continue ;; esac
        [[ $__io_fd_n -ge $1 ]] || continue
        if [[ $__io_fd_n -le 9 ]]; then
            eval "exec $__io_fd_n>&-"
        else
            { exec {__io_fd_n}>&-; } 2>/dev/null
        fi
    done
    return 0
}
