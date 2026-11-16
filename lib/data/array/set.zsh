
# See set.
__data_array_set() {
    emulate -L zsh
    shlibs.isvarname "$1" || return 2
    case ${2#-} in ''|*[!0-9]*) return 2 ;; esac
    local __data_array_set_n=${(P)#1} __data_array_set_i=$2
    (( __data_array_set_i < 0 )) && __data_array_set_i=$(( __data_array_set_n + __data_array_set_i ))
    (( __data_array_set_i < 0 || __data_array_set_i > __data_array_set_n )) && return 1
    eval "$1[$(( __data_array_set_i + 1 ))]=\$3"
}
