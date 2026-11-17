
# See ismap.  bash 4.3+: an associative array (declare -A, global or local to a caller).  bash 5 reads
# the attribute flags with ${NAME@a}, no process.  bash 4.4 has @a but can lose the flags of an empty
# array, so it trusts @a only when it shows A and otherwise reads `declare -p NAME` in a subshell;
# bash 4.3 has no @a and always reads `declare -p`.  data.map.has, .keys, .values, .print and .undeclare
# call this first, so on 4.4 they fork only for an empty map (or a name that is not a map).
# Written for bash 4.3+: an older bash runs the portable default instead.
#if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/data/map/ismap"; return; fi
if shlibs.bashbefore 4 3; then return 1; fi

if (( BASH_VERSINFO[0] >= 5 )); then
    __data_map_ismap() {
        (( $# == 1 )) || return 2
        shlibs.isvarname "$1" || return 2
        local __ami_f
        eval "__ami_f=\${$1@a}"
        [[ $__ami_f == *A* ]]
    }
elif (( BASH_VERSINFO[1] >= 4 )); then
    __data_map_ismap() {
        (( $# == 1 )) || return 2
        shlibs.isvarname "$1" || return 2
        local __ami_f
        eval "__ami_f=\${$1@a}"
        # trust @a only when it shows the flag: an empty array can lose its flags there
        [[ $__ami_f == *A* ]] && return 0
        __ami_f=$(declare -p "$1" 2>/dev/null) || return 1
        __ami_f=${__ami_f#declare -}
        [[ ${__ami_f%% *} == *A* ]]
    }
else
    __data_map_ismap() {
        (( $# == 1 )) || return 2
        shlibs.isvarname "$1" || return 2
        local __ami_f
        __ami_f=$(declare -p "$1" 2>/dev/null) || return 1
        __ami_f=${__ami_f#declare -}
        [[ ${__ami_f%% *} == *A* ]]
    }
fi
