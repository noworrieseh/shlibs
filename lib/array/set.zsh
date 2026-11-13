
# See set.
__array_set() {
    emulate -L zsh
    case $1 in ''|[0-9]*|*[!A-Za-z0-9_]*) return 2 ;; esac
    case ${2#-} in ''|*[!0-9]*) return 2 ;; esac
    local __array_set_n=${(P)#1} __array_set_i=$2
    (( __array_set_i < 0 )) && __array_set_i=$(( __array_set_n + __array_set_i ))
    (( __array_set_i < 0 || __array_set_i > __array_set_n )) && return 1
    eval "$1[$(( __array_set_i + 1 ))]=\$3"
}
