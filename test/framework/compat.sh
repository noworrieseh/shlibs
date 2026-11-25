# Shell differences the test framework needs, in one place.  Everything else in
# test/framework sticks to syntax bash 3, bash 4+ and zsh share.  To support a
# new shell (ksh, dash, ...), add a branch here.

if [ -n "${ZSH_VERSION:-}" ]; then
    # names of functions starting with $1, sorted
    __t_functions()   { print -l ${(ok)functions[(I)${1}*]}; }
    __t_is_function() { (( $+functions[$1] )); }
    # names of the variables (scalars, arrays, maps) starting with $1 that are set, sorted
    __t_vars()        { print -l ${(ok)parameters[(I)${1}*]}; }
elif [ "${TEST_SHELL:-}" = sh ] || [ "${TEST_SHELL_CMD##*/}" = dash ] || [ -n "${DASH_VERSION:-}" ]; then
    # dash has no compgen, declare -F or $(set -o) function list.  The test file is known, so list
    # its POSIX function definitions directly; command -v finds functions once the file is sourced.
    __t_functions() {
        sed -n 's/^[[:space:]]*\([A-Za-z_][A-Za-z0-9_]*\)[[:space:]]*()[[:space:]]*.*/\1/p' \
            "$TEST_FILE" | grep "^$1" | sort -u
    }
    __t_is_function() { command -v "$1" >/dev/null 2>&1; }
    # dash's `set` prints variables only (not function bodies), like bash's `set` in POSIX mode,
    # so the names can be extracted from its assignments.
    __t_vars() {
        set | sed -n 's/^\([A-Za-z_][A-Za-z0-9_]*\)=.*/\1/p' | grep "^$1" | sort -u
    }
else
    __t_functions()   { compgen -A function "$1" | sort; }
    __t_is_function() { declare -F "$1" >/dev/null 2>&1; }
    # compgen -v: every kind of variable, in bash 3.2 and in POSIX mode too (not `set`, which
    # also prints function bodies, so a test's own text would match)
    __t_vars()        { compgen -v "$1" | sort; }
fi
