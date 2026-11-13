
# bash and zsh (native associative arrays): drop the array and its NAME.get, NAME.set, ... aliases.
__map_undeclare() {
    case $1 in ''|[0-9]*|*[!A-Za-z0-9_]*) return 2 ;; esac
    local item
    unset "$1"
    for item in get set delete keys values has undeclare; do
        unalias "$1.$item" 2>/dev/null
    done
    return 0
}
