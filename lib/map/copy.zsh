
# map.copy SRC DST (see copy).  zsh: all keys and values at once.
shlibs.import map.global
shlibs.import map.ismap
__map_copy() {
    map.ismap "$1" || return 2
    shlibs.isvarname "$2" || return 2
    map.global "$2" || return
    eval "$2=(\"\${(@kv)$1}\")"
}
