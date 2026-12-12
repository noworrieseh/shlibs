# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray data.array._int shell.retvar

# data.array.remove_at NAME INDEX [OUTVAR] (see remove_at).  bash (3.2 on): the array is rebuilt from
# the slices before and after INDEX in one assignment, so a sparse array comes back compacted, as
# with shift/pop.
__data_array_remove_at() {
    [ $# -ge 2 ] && [ $# -le 3 ] || return 2
    data.array.isarray "$1" || return 2
    [ -z "$3" ] || shlibs.isvarname "$3" || return 2
    local __data_array_remove_at_n __data_array_remove_at_i=$2 __data_array_remove_at_v
    # the index: 0-99 and -1 to -9 as they are; anything else through __data_array_int (leading
    # zeros, -0, a sign, a huge number), status 2 for one that is not an integer
    case $__data_array_remove_at_i in
        [0123456789]|[123456789][0123456789]|-[123456789]) ;;
        *) __data_array_int "$__data_array_remove_at_i" __data_array_remove_at_i; [ $? -lt 2 ] || return 2 ;;
    esac
    eval "__data_array_remove_at_n=\${#$1[@]}"
    [ "$__data_array_remove_at_i" -lt 0 ] && __data_array_remove_at_i=$((__data_array_remove_at_n + __data_array_remove_at_i))
    if [ "$__data_array_remove_at_i" -lt 0 ] || [ "$__data_array_remove_at_i" -ge "$__data_array_remove_at_n" ]; then
        [ -n "$3" ] && shell.retvar "$3" ""
        return 1
    fi
    # ${NAME[I]}, not ${NAME[@]:I:1}: bash 3.2 joins a newline in the element into a space there
    eval "__data_array_remove_at_v=\${$1[__data_array_remove_at_i]}
          $1=(\"\${$1[@]:0:__data_array_remove_at_i}\" \"\${$1[@]:__data_array_remove_at_i+1}\")"
    shell.retvar "$3" "$__data_array_remove_at_v"
}
