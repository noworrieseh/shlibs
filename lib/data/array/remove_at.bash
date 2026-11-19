
# data.array.remove_at NAME INDEX [OUTVAR] (see remove_at).  bash (3.2 on): the array is rebuilt from
# the slices before and after INDEX in one assignment, so a sparse array comes back compacted, as
# with pop.
__data_array_remove_at() {
    shlibs.isvarname "$1" || return 2
    case ${2#-} in ''|*[!0-9]*) return 2 ;; esac
    [ -z "$3" ] || shlibs.isvarname "$3" || return 2
    local __data_array_remove_at_n __data_array_remove_at_i=$2 __data_array_remove_at_v
    eval "__data_array_remove_at_n=\${#$1[@]}"
    [ "$__data_array_remove_at_i" -lt 0 ] && __data_array_remove_at_i=$((__data_array_remove_at_n + __data_array_remove_at_i))
    if [ "$__data_array_remove_at_i" -lt 0 ] || [ "$__data_array_remove_at_i" -ge "$__data_array_remove_at_n" ]; then
        [ -n "$3" ] && shlibs.retvar "$3" ""
        return 1
    fi
    # ${NAME[I]}, not ${NAME[@]:I:1}: bash 3.2 joins a newline in the element into a space there
    eval "__data_array_remove_at_v=\${$1[__data_array_remove_at_i]}
          $1=(\"\${$1[@]:0:__data_array_remove_at_i}\" \"\${$1[@]:__data_array_remove_at_i+1}\")"
    shlibs.retvar "$3" "$__data_array_remove_at_v"
}
