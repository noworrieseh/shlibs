
# See ismap.  bash 4.3+: an associative array (declare -A, global or local to a caller).  bash 5 reads
# the attribute flags with ${NAME@a}, no process; bash 4.3 has no @a and 4.4 gets it wrong for an
# empty array, so there the flags come from `declare -p NAME` in a subshell.
# Written for bash 4.3+: an older bash runs the portable default instead.
if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/map/ismap"; return; fi

if (( BASH_VERSINFO[0] >= 5 )); then
    __map_ismap() {
        (( $# == 1 )) || return 2
        shlibs.isvarname "$1" || return 2
        local __ami_f
        eval "__ami_f=\${$1@a}"
        [[ $__ami_f == *A* ]]
    }
else
    __map_ismap() {
        (( $# == 1 )) || return 2
        shlibs.isvarname "$1" || return 2
        local __ami_f
        __ami_f=$(declare -p "$1" 2>/dev/null) || return 1
        __ami_f=${__ami_f#declare -}
        [[ ${__ami_f%% *} == *A* ]]
    }
fi
