# See open.  zsh: exec {var}<FILE (a number above 9 before < or > is read as a command name).
__fs_fd_open() {
    [[ $# -eq 3 ]] || return 2
    shlibs.isvarname "$1" || return 2
    local __fs_fd_n
    case $2 in
        r) [[ -r $3 ]] || return 1; exec {__fs_fd_n}<"$3" || return 1 ;;
        w) [[ -e $3 ]] || return 1; exec {__fs_fd_n}>"$3" || return 1 ;;
        *) return 2 ;;
    esac
    eval "$1=\$__fs_fd_n"
}
