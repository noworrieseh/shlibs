
# data.array.insert_at NAME INDEX VALUE... (see insert_at).  zsh: arrays are 1-based, so the slices
# are NAME[1,INDEX] and NAME[INDEX+1,-1]; the array is rebuilt from them and the VALUEs in one
# assignment.
__data_array_insert_at() {
    emulate -L zsh
    shlibs.isvarname "$1" || return 2
    case ${2#-} in ''|*[!0-9]*) return 2 ;; esac
    local __data_array_insert_at_a=$1 __data_array_insert_at_n=${(P)#1} __data_array_insert_at_i=$2
    shift 2
    (( __data_array_insert_at_i < 0 )) && __data_array_insert_at_i=$(( __data_array_insert_at_n + __data_array_insert_at_i ))
    (( __data_array_insert_at_i >= 0 && __data_array_insert_at_i <= __data_array_insert_at_n )) || return 1
    (( $# > 0 )) || return 0
    eval "$__data_array_insert_at_a=(\"\${(@)${__data_array_insert_at_a}[1,$__data_array_insert_at_i]}\" \"\$@\" \"\${(@)${__data_array_insert_at_a}[$(( __data_array_insert_at_i + 1 )),-1]}\")"
}
