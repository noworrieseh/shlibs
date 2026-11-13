
# See reverse.  (Oa) lists the elements in reverse order.
__array_reverse() {
    emulate -L zsh
    case $1 in ''|[0-9]*|*[!A-Za-z0-9_]*) return 2 ;; esac
    eval "$1=(\"\${(@Oa)$1}\")"
}
