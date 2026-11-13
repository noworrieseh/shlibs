
# bash 4.3+: assigning () empties the whole array at once.
__array_clear() {
    case $1 in ''|[0-9]*|*[!A-Za-z0-9_]*) return 2 ;; esac
    eval "$1=()"
}
