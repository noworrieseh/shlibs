
# array.copy SRC DST   copy the array SRC into a new array DST (see copy for the contract).
# bash, bash 3 and zsh (copy.bash3 and copy.zsh source this file): array.declare DST with SRC's
# elements; "${SRC[@]}" is expanded once, inside the eval, and is the same in 0- and 1-based arrays.
shlibs.import array.declare
__array_copy() {
    shlibs.isvarname "$1" || return 2
    shlibs.isvarname "$2" || return 2
    typeset -p "$1" >/dev/null 2>&1 || return 1
    eval "__array_declare \"\$2\" \"\${$1[@]}\""
}
