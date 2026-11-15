
# array.global NAME [VALUE...]   create the global array NAME with the given elements.  Arrays are
# indexed from 0 in every shell, and are used only through array.*.
# Status 0; 1 when NAME is already taken (any variable, even declared without a value or local to a
# calling function, or an array: undeclare it first, or use array.clear to empty it); 2 for a bad name.
# In bash and zsh NAME is an ordinary array; in POSIX sh it is emulated (see global).
__array_global() {
    shlibs.isvarname "$1" || return 2
    typeset -p "$1" >/dev/null 2>&1 && return 1
    local __array_global_n=$1
    shift
    eval "$__array_global_n=()"
    if [ $# -gt 0 ]; then
        eval "$__array_global_n=(\"\$@\")"
    fi
}
