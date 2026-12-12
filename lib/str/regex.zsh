# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import shell.retvar

# See regex.  zsh keeps the groups in $match, which noksharrays makes 1-based, so this
# works whether or not the caller runs under shlibs.compat.
#
# zsh's [[ =~ ]] returns 1 both for no match and for a regex that does not compile (it only
# prints an error), so on a failed match the regex is checked once, in a subshell, and the
# answer is kept in __str_regex_valid (keyed by the regex) for the next call.
typeset -gA __str_regex_valid

__str_regex() {
    setopt localoptions noksharrays
    if ! { [[ $1 =~ $2 ]]; } 2>/dev/null; then
        if [[ -z ${__str_regex_valid[$2]-} ]]; then
            if [[ -z $( { [[ '' =~ $2 ]]; } 2>&1 ) ]]; then
                __str_regex_valid[$2]=y
            else
                __str_regex_valid[$2]=n
            fi
        fi
        if [[ ${__str_regex_valid[$2]} == y ]]; then
            [[ -z $3 ]] || shell.retvar "$3" '' || return 2
            return 1
        fi
        return 2
    fi
    shell.retvar "$3" "${match[1]-}"
}
