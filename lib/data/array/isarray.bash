# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# data.array.isarray NAME   status 0 if NAME is an indexed array (declared by data.array.global or natively,
# empty included, global or local to a caller); 1 if not (unset, a scalar, an associative array or
# map); 2 for a bad name.
#
# bash 5: the ${NAME@a} attribute flags, no process.  bash 4.4: @a can lose the flags of an empty
# array, so it is trusted only when it shows a, and otherwise the flags come from `declare -p NAME`
# in a subshell.  bash 3.2 to 4.3 have no @a: always `declare -p NAME`, in a subshell.
if (( BASH_VERSINFO[0] >= 5 )); then
    __data_array_isarray() {
        (( $# == 1 )) || return 2
        shlibs.isvarname "$1" || return 2
        local __data_array_ia_f
        eval "__data_array_ia_f=\${$1@a}"
        [[ $__data_array_ia_f == *a* ]]
    }
elif (( BASH_VERSINFO[0] == 4 && BASH_VERSINFO[1] >= 4 )); then
    __data_array_isarray() {
        (( $# == 1 )) || return 2
        shlibs.isvarname "$1" || return 2
        local __data_array_ia_f
        eval "__data_array_ia_f=\${$1@a}"
        # trust @a only when it shows the flag: an empty array can lose its flags there
        [[ $__data_array_ia_f == *a* ]] && return 0
        __data_array_ia_f=$(declare -p "$1" 2>/dev/null) || return 1
        __data_array_ia_f=${__data_array_ia_f#declare -}
        __data_array_ia_f=${__data_array_ia_f%% *}
        [[ $__data_array_ia_f == *a* ]]
    }
elif (( BASH_VERSINFO[0] < 4 )); then
    __data_array_isarray() {
        (( $# == 1 )) || return 2
        shlibs.isvarname "$1" || return 2
        compgen -A arrayvar -X "!$1" >/dev/null
    }
else
    __data_array_isarray() {
        (( $# == 1 )) || return 2
        shlibs.isvarname "$1" || return 2
        local __data_array_ia_f
        __data_array_ia_f=$(declare -p "$1" 2>/dev/null) || return 1
        __data_array_ia_f=${__data_array_ia_f#declare -}
        __data_array_ia_f=${__data_array_ia_f%% *}
        [[ $__data_array_ia_f == *a* ]]
    }
fi
