# Shell differences the test framework needs, in one place.  Everything else in
# test/framework sticks to syntax bash 3, bash 4+ and zsh share.  To support a
# new shell (ksh, dash, ...), add a branch here.

if [ -n "${ZSH_VERSION:-}" ]; then
    # names of functions starting with $1, sorted
    __t_functions()   { print -l ${(ok)functions[(I)${1}*]}; }
    __t_is_function() { (( $+functions[$1] )); }
else
    __t_functions()   { compgen -A function "$1" | sort; }
    __t_is_function() { declare -F "$1" >/dev/null 2>&1; }
fi

# __t_clock: set __T_NOW to the current time in microseconds (for perf / assert_perf).
# zsh and bash 5+ read a clock variable without forking; bash 3 and 4 have none,
# so they ask perl once per reading.  __t_clock fails when no clock is available.
if [ -n "${ZSH_VERSION:-}" ]; then
    zmodload -F zsh/datetime p:epochtime 2>/dev/null
    __t_clock() {
        setopt localoptions noksharrays
        (( $+parameters[epochtime] )) || return 1
        __T_NOW=$(( epochtime[1] * 1000000 + epochtime[2] / 1000 ))
    }
elif [ -n "${EPOCHREALTIME:-}" ]; then
    __t_clock() { __T_NOW=${EPOCHREALTIME//[!0-9]/}; }
else
    __t_clock() {
        __T_NOW=$(perl -MTime::HiRes=time -e 'printf "%.0f", time() * 1e6' 2>/dev/null) && [ -n "$__T_NOW" ]
    }
fi
