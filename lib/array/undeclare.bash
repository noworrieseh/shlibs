
# array.undeclare NAME   remove the array NAME
__array_undeclare() {
    shlibs.isvarname "$1" || return 2
    unset "$1"
}
