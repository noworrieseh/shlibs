
# See rmdups.  (u) drops repeats, keeping the first.
__data_array_rmdups() {
    emulate -L zsh
    shlibs.isvarname "$1" || return 2
    eval "$1=(\"\${(@u)$1}\")"
}
