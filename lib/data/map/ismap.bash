# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See ismap (NAME...: every NAME must be a map).  bash 4.3+: an associative array (declare -A, global
# or local to a caller).  bash 5 reads
# the attribute flags with ${NAME@a}, no process.  bash 4.4 has @a but can lose the flags of an empty
# array, so it trusts @a only when it shows A and otherwise reads `declare -p NAME` in a subshell;
# bash 4.3 has no @a and always reads `declare -p`.  data.map.has, .keys, .values, .print and .undeclare
# call this first, so on 4.4 they fork only for an empty map (or a name that is not a map).
# Written for bash 4.3+: an older bash runs the portable default instead.
if shlibs.bashbefore 4 3; then return 1; fi

if (( BASH_VERSINFO[0] >= 5 )); then
    __data_map_ismap() {
        (( $# > 0 )) || return 2
        local __ami_f __ami_n __ami_r=0
        for __ami_n in "$@"; do
            shlibs.isvarname "$__ami_n" || return 2
            eval "__ami_f=\${$__ami_n@a}"
            [[ $__ami_f == *A* ]] || __ami_r=1
        done
        return $__ami_r
    }
elif (( BASH_VERSINFO[1] >= 4 )); then
    __data_map_ismap() {
        (( $# > 0 )) || return 2
        local __ami_f __ami_n __ami_r=0
        for __ami_n in "$@"; do
            shlibs.isvarname "$__ami_n" || return 2
            eval "__ami_f=\${$__ami_n@a}"
            # trust @a only when it shows the flag: an empty array can lose its flags there
            [[ $__ami_f == *A* ]] && continue
            __ami_f=$(declare -p "$__ami_n" 2>/dev/null) || { __ami_r=1; continue; }
            __ami_f=${__ami_f#declare -}
            [[ ${__ami_f%% *} == *A* ]] || __ami_r=1
        done
        return $__ami_r
    }
else
    __data_map_ismap() {
        (( $# > 0 )) || return 2
        local __ami_f __ami_n __ami_r=0
        for __ami_n in "$@"; do
            shlibs.isvarname "$__ami_n" || return 2
            __ami_f=$(declare -p "$__ami_n" 2>/dev/null) || { __ami_r=1; continue; }
            __ami_f=${__ami_f#declare -}
            [[ ${__ami_f%% *} == *A* ]] || __ami_r=1
        done
        return $__ami_r
    }
fi
