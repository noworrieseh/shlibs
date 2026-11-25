shlibs.import data.array.isarray

# data.array.undeclare NAME   remove the array NAME
__data_array_undeclare() {
    [ $# -eq 1 ] || return 2
    data.array.isarray "$1" || return 2
    unset "$1"
}
