
# array.undeclare NAME   remove the array NAME
__array_undeclare() {
    case $1 in ''|[0-9]*|*[!A-Za-z0-9_]*) return 2 ;; esac
    unset "$1"
}
