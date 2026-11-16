
# See reverse.  (Oa) lists the elements in reverse order.
__data_array_reverse() {
    emulate -L zsh
    shlibs.isvarname "$1" || return 2
    eval "$1=(\"\${(@Oa)$1}\")"
}
