
# array.push NAME VALUE...   append the elements
__array_push() {
    case $1 in ''|[0-9]*|*[!A-Za-z0-9_]*) return 2 ;; esac
    local __array_push_n=$1
    shift
    [ $# -gt 0 ] || return 0
    eval "$__array_push_n+=(\"\$@\")"
}
