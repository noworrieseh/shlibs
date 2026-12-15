# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import is.digit

# See close.
__io_fd_close() {
    is.digit "$1" || return 2
    case $1 in 0|1|2) return 0 ;; esac
    local __io_fd_n=$1
    exec {__io_fd_n}>&-
}
