
# See rmdups.  (u) drops repeats, keeping the first.
__array_rmdups() {
    emulate -L zsh
    case $1 in ''|[0-9]*|*[!A-Za-z0-9_]*) return 2 ;; esac
    eval "$1=(\"\${(@u)$1}\")"
}
