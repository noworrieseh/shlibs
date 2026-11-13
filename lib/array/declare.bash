
# array.declare NAME [VALUE...]   create the array NAME (emptying it if it exists), with the
# given elements.  Arrays are indexed from 0 in every shell, and are used only through array.*.
# In bash and zsh NAME is an ordinary array; in POSIX sh it is emulated (see declare).
__array_declare() {
    case $1 in ''|[0-9]*|*[!A-Za-z0-9_]*) return 2 ;; esac
    local __array_declare_n=$1
    shift
    eval "$__array_declare_n=()"
    if [ $# -gt 0 ]; then
        eval "$__array_declare_n=(\"\$@\")"
    fi
}
