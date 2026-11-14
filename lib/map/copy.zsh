
# map.copy SRC DST (see copy).  zsh: all keys and values at once.
shlibs.import map.declare
shlibs.import map.ismap
__map_copy() {
    __map_ismap "$1" || return 2
    shlibs.isvarname "$2" || return 2
    __map_declare "$2" || return
    eval "$2=(\"\${(@kv)$1}\")"
}
