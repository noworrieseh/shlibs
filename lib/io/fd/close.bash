# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import is.digit

# See close.  bash 4.1+.
if shlibs.bashbefore 4 1; then return 1; fi

__io_fd_close() {
    is.digit "$1" || return 2
    case $1 in 0|1|2) return 0 ;; esac
    local __io_fd_n=$1
    exec {__io_fd_n}>&-
}
