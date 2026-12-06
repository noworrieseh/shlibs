# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import str.isdigit io.fd.copy ext.fs.cat

# See copyall.  bash: the first 4096 bytes with io.fd.copy (read -n, no process), which is all of a
# small source; only when that many came is the rest copied by one ext.fs.cat.
__io_fd_copyall() {
    [[ $# -eq 1 ]] || return 2
    str.isdigit "$1" || return 2
    local __io_fca_got=0
    io.fd.copy "$1" 4096 __io_fca_got
    case $? in
        0) (( __io_fca_got < 4096 )) && return 0 ;;   # fewer than asked: the source ended
        1) return 0 ;;                                # nothing was left
        *) return 3 ;;
    esac
    ext.fs.cat - <&"$1" || return 3
}
