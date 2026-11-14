
# array.isarray NAME   status 0 if NAME is an indexed array (declared by array.declare or natively,
# empty included, global or local to a caller); 1 if not (unset, a scalar, an associative array or
# map); 2 for a bad name.
#
# bash 5: the ${NAME@a} attribute flags, no process.  bash 3.2 to 4.x (isarray.bash3 sources this
# file): ${NAME@a} is missing (4.3) or wrong for an empty array (4.4), so the flags are read from
# `declare -p NAME` in a subshell.
if (( BASH_VERSINFO[0] >= 5 )); then
    __array_isarray() {
        (( $# == 1 )) || return 2
        shlibs.isvarname "$1" || return 2
        local __array_ia_f
        eval "__array_ia_f=\${$1@a}"
        [[ $__array_ia_f == *a* ]]
    }
else
    __array_isarray() {
        (( $# == 1 )) || return 2
        shlibs.isvarname "$1" || return 2
        local __array_ia_f
        __array_ia_f=$(declare -p "$1" 2>/dev/null) || return 1
        __array_ia_f=${__array_ia_f#declare -}
        __array_ia_f=${__array_ia_f%% *}
        [[ $__array_ia_f == *a* ]]
    }
fi
