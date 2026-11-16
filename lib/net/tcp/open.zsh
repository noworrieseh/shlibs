
# See open.  zsh: ztcp from the zsh/net/tcp module (loaded here) leaves the descriptor in REPLY.
zmodload zsh/net/tcp 2>/dev/null

__net_tcp_open() {
    [[ $# -eq 3 ]] || return 2
    shlibs.isvarname "$3" || return 2
    local REPLY
    ztcp "$1" "$2" 2>/dev/null || return 1
    shlibs.retvar "$3" "$REPLY"
}
