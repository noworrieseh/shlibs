
# map.copy SRC DST   copy the map SRC into a new map DST (see copy for the contract).
# zsh: one assignment from SRC's key/value list; "${(@kv)SRC}" keeps empty values and is expanded
# once, inside the eval.
shlibs.import map.declare
__map_copy() {
    shlibs.isvarname "$1" || return 2
    shlibs.isvarname "$2" || return 2
    typeset -p "$1" >/dev/null 2>&1 || return 1
    __map_declare "$2" || return
    eval "$2=(\"\${(@kv)$1}\")"
}
