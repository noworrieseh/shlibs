# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

shlibs.import str.isdigit io.fd.close

# See close.  A descriptor that ztcp opened is closed with ztcp -c; any other with io.fd.close (exec
# {fd}>&-).  It used to be `eval "exec N>&-"`, which zsh reads as a command named N when N is above 9:
# the exec failed and ended the (sub)shell (a TLS check's subshell detaching a descriptor of 10 or more).
zmodload zsh/net/tcp 2>/dev/null

__net_tcp_close() {
    str.isdigit "$1" || return 2
    ztcp -c "$1" 2>/dev/null || io.fd.close "$1"
}
