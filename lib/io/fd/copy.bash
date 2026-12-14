# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import str.isdigit

# See copy.  bash: up to 4096 bytes are read with read -r -d '' -n, which stops after the bytes still
# wanted or at a NUL (which it takes, and which is written back), in the C locale so that a character
# is a byte.  bash reads a pipe or a socket one byte per system call, about 1.3 us a byte against 3 to
# 5 ms for a dd, so a larger count goes to the portable dd loop (__io_fd_copy_dd, sourced from the
# default).  Moved from net.tcp.recvfile.bash.
shlibs.base

__io_fd_copy() {
    [[ $# -eq 2 || $# -eq 3 ]] || return 2
    str.isdigit "$1" "$2" || return 2
    [[ $# -eq 2 ]] || shlibs.isvarname "$3" || return 2
    (( 10#$2 <= 4096 )) || { __io_fd_copy_dd "$@"; return; }
    local __io_fc_lc=${LC_ALL-} LC_ALL=C __io_fc_left=$((10#$2)) __io_fc_c __io_fc_rc __io_fc_got=0
    while (( __io_fc_left > 0 )); do
        IFS= read -r -d '' -n "$__io_fc_left" -u "$1" __io_fc_c
        __io_fc_rc=$?
        if (( ${#__io_fc_c} == __io_fc_left )); then
            printf '%s' "$__io_fc_c" || break
            __io_fc_got=$(( __io_fc_got + ${#__io_fc_c} ))
            break
        fi
        if (( __io_fc_rc != 0 )); then             # the stream ended
            printf '%s' "$__io_fc_c"
            __io_fc_got=$(( __io_fc_got + ${#__io_fc_c} ))
            break
        fi
        printf '%s\0' "$__io_fc_c" || break        # read stopped at a NUL
        __io_fc_got=$(( __io_fc_got + ${#__io_fc_c} + 1 ))
        __io_fc_left=$(( __io_fc_left - ${#__io_fc_c} - 1 ))
    done
    LC_ALL=$__io_fc_lc
    [[ $# -lt 3 ]] || eval "$3=\$__io_fc_got"
    (( __io_fc_got > 0 || 10#$2 == 0 ))
}
