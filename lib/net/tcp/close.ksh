# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import io.fd.close

# See close.  ksh93 takes one digit before >&-: io.fd.close closes the descriptor with exec {VAR}>&- and
# takes it off the list open.ksh added it to (io/fd/close.ksh).
__net_tcp_close() {
    [ $# -eq 1 ] || return 2
    io.fd.close "$1"
}
