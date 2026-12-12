# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import shell.retvar

# See open.  zsh: ztcp from the zsh/net/tcp module (loaded here) leaves the descriptor in REPLY.
zmodload zsh/net/tcp 2>/dev/null

__net_tcp_open() {
    [ "${1-}" != -p ] || { [ $# -ge 2 ] || return 2; shift 2; }   # (PREFIX: the sh helper's files)
    [[ $# -eq 3 ]] || return 2
    shlibs.isvarname "$3" || return 2
    local REPLY
    ztcp "$1" "$2" 2>/dev/null || return 1
    shell.retvar "$3" "$REPLY"
}
