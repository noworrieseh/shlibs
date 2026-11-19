# Shell differences the test framework needs, in one place.  Everything else in
# test/framework sticks to syntax bash 3, bash 4+ and zsh share.  To support a
# new shell (ksh, dash, ...), add a branch here.

if [ -n "${ZSH_VERSION:-}" ]; then
    # names of functions starting with $1, sorted
    __t_functions()   { print -l ${(ok)functions[(I)${1}*]}; }
    __t_is_function() { (( $+functions[$1] )); }
    # names of the variables (scalars, arrays, maps) starting with $1 that are set, sorted
    __t_vars()        { print -l ${(ok)parameters[(I)${1}*]}; }
else
    __t_functions()   { compgen -A function "$1" | sort; }
    __t_is_function() { declare -F "$1" >/dev/null 2>&1; }
    # compgen -v: every kind of variable, in bash 3.2 and in POSIX mode too (not `set`, which
    # also prints function bodies, so a test's own text would match)
    __t_vars()        { compgen -v "$1" | sort; }
fi
