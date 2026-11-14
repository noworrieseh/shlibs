
# See open.
__net_open() {
    [[ $# -eq 3 ]] || return 2
    shlibs.isvarname "$3" || return 2
    local __net_open_fd
    { exec {__net_open_fd}<>"/dev/tcp/$1/$2"; } 2>/dev/null || return 1
    __shlibs_retvar "$3" "$__net_open_fd"
}
