
# See sort.  zsh sorts natively; emulate -L makes the arrays behave the same whatever
# options the caller (for example shlibs.compat) has set, and restores them on return.
__array_sort() {
    emulate -L zsh
    case $1 in ''|[0-9]*|*[!A-Za-z0-9_]*) return 2 ;; esac
    local LC_ALL=C
    eval "$1=(\"\${(@o)$1}\")"
}
