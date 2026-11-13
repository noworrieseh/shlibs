
# array.clear NAME   remove every element, keeping the array
__array_clear() {
    case $1 in ''|[0-9]*|*[!A-Za-z0-9_]*) return 2 ;; esac
    eval "$1=()"
}
