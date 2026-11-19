
# data.array.fill: same as the default, but on a native array.  Status 0; 2 for a bad NAME.
__data_array_fill() {
    shlibs.isvarname "$1" || return 2
    local __arf_name=$1
    shift
    eval "$__arf_name=()"
    if [ $# -gt 0 ]; then
        eval "$__arf_name=(\"\$@\")"
    fi
}
