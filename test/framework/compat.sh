# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# Shell differences the test framework needs, in one place.  Everything else in
# test/framework sticks to syntax bash 3, bash 4+ and zsh share.  To support a
# new shell (ksh, dash, ...), add a branch here.

if [ -n "${ZSH_VERSION:-}" ]; then
    # names of functions starting with $1, sorted
    # (in an eval: ksh93 parses this whole file, and these expansions are zsh's alone)
    eval '__t_functions()   { print -l ${(ok)functions[(I)${1}*]}; }'
    eval '__t_is_function() { (( $+functions[$1] )); }'
    # names of the variables (scalars, arrays, maps) starting with $1 that are set, sorted
    eval '__t_vars()        { print -l ${(ok)parameters[(I)${1}*]}; }'
    # t_option_on NAME: status 0 when the set -o option NAME is on (for tests of option handling)
    t_option_on()     { [[ -o $1 ]]; }
elif [ -n "${KSH_VERSION:-}" ] && (eval '[ -n "${.sh.version-}" ]') 2>/dev/null; then
    # ksh93.  `typeset +f` lists functions (NAME() for POSIX ones); a function with a `local` is the
    # wrapper NAME around NAME__sk (lib/shlibs/source.ksh): only NAME is a test.  `typeset +` lists the
    # variables, without values or function bodies.
    __t_functions()   { typeset +f | sed 's/()$//' | grep "^$1" | grep -v '__sk$' | sort; }
    __t_is_function() { typeset -f "$1" >/dev/null 2>&1; }
    __t_vars()        { typeset + | grep "^$1" | sort -u; }
    # a test file is read as a module is (shlibs.source): ksh93 has no `local`, and parses a dot script
    # whole (see lib/shlibs/source.ksh)
    __t_source()      { __shlibs_source "$1"; }
    # `set +o` is one line here, `set --default --noglob --pipefail ...`: the options that are on
    t_option_on()     { case " $(set +o) " in *" --$1 "*) return 0 ;; esac; return 1; }
    # ksh93 predefines the alias r='hist -s', which beats a test's helper function r (net.http.crawl's)
    unalias r 2>/dev/null
elif [ "${TEST_SHELL:-}" = dash ] || [ "${TEST_SHELL_CMD##*/}" = dash ] || [ -n "${DASH_VERSION:-}" ]; then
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
    t_option_on()     { case $(set +o) in *"set -o $1"*) return 0 ;; esac; return 1; }
else
    __t_functions()   { compgen -A function "$1" | sort; }
    __t_is_function() { declare -F "$1" >/dev/null 2>&1; }
    # compgen -v: every kind of variable, in bash 3.2 and in POSIX mode too (not `set`, which
    # also prints function bodies, so a test's own text would match)
    __t_vars()        { compgen -v "$1" | sort; }
    t_option_on()     { case $(set +o) in *"set -o $1"*) return 0 ;; esac; return 1; }
fi
