
# array.push NAME VALUE...   append the elements
__array_push() {
    shlibs.isvarname "$1" || return 2
    local __array_push_n=$1
    shift
    [ $# -gt 0 ] || return 0
    eval "$__array_push_n+=(\"\$@\")"
}
