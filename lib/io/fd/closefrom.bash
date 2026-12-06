# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import str.isdigit shlibs.optiondisable shlibs.optiondone

# See closefrom.  bash (3.2 on) names any descriptor before >&-, so every number from FD up is closed:
# io.fd.open hands out 10 and up, and /dev/tcp sockets (net.tcp.open.bash) are there too.  bash's own
# descriptors (255, the script) are close-on-exec; closing them in a subshell that only execs or runs
# code it has read is harmless.
__io_fd_closefrom() {
    [ $# -eq 1 ] && str.isdigit "$1" && [ "$1" -ge 3 ] || return 2
    local __io_fd_f __io_fd_n
    shlibs.optiondisable noglob
    for __io_fd_f in /dev/fd/*; do
        __io_fd_n=${__io_fd_f##*/}
        case $__io_fd_n in ''|*[!0123456789]*) continue ;; esac
        [ "$__io_fd_n" -ge "$1" ] || continue
        eval "exec $__io_fd_n>&-"
    done
    shlibs.optiondone
    return 0
}
