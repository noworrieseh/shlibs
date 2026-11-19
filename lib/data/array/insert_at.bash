
# data.array.insert_at NAME INDEX VALUE... (see insert_at).  bash (3.2 on): the array is rebuilt from
# the slice before INDEX, the VALUEs and the slice from INDEX, in one assignment.
__data_array_insert_at() {
    shlibs.isvarname "$1" || return 2
    case ${2#-} in ''|*[!0-9]*) return 2 ;; esac
    local __data_array_insert_at_a=$1 __data_array_insert_at_n __data_array_insert_at_i=$2
    shift 2
    eval "__data_array_insert_at_n=\${#${__data_array_insert_at_a}[@]}"
    [ "$__data_array_insert_at_i" -lt 0 ] && __data_array_insert_at_i=$((__data_array_insert_at_n + __data_array_insert_at_i))
    [ "$__data_array_insert_at_i" -ge 0 ] && [ "$__data_array_insert_at_i" -le "$__data_array_insert_at_n" ] || return 1
    [ $# -gt 0 ] || return 0
    eval "$__data_array_insert_at_a=(\"\${${__data_array_insert_at_a}[@]:0:__data_array_insert_at_i}\" \"\$@\" \"\${${__data_array_insert_at_a}[@]:__data_array_insert_at_i}\")"
}
