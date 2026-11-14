
# See ismap.  zsh: the (t) type flag is "association", "association-local" ..., no process.
__map_ismap() {
    (( $# == 1 )) || return 2
    shlibs.isvarname "$1" || return 2
    [[ ${(tP)1} == association* ]]
}
