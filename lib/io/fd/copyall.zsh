# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import str.isdigit io.fd.copy

# See copyall.  zsh: io.fd.copy in 64 KB steps (read -k, no process) until a step comes back short.
__io_fd_copyall() {
    [[ $# -eq 1 ]] || return 2
    str.isdigit "$1" || return 2
    local __io_fca_got
    while :; do
        io.fd.copy "$1" 65536 __io_fca_got
        case $? in
            0) (( __io_fca_got == 65536 )) || return 0 ;;   # a short step: the source ended
            1) return 0 ;;                                  # nothing was left
            *) return 3 ;;
        esac
    done
}
