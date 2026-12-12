# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import shell.retvar

# regex.match for zsh: see the default.  [[ =~ ]] (zsh/regex: the C library's regcomp) with no
# process; bashrematch puts the match in BASH_REMATCH, ksharrays numbers it from 0, and nocasematch
# (local to the function) is -i.  zsh gives the same status, 1, for no match and for an ERE that does
# not compile (it only prints a message), so after a 1 the ERE is compiled once more with stderr sent
# to a scratch file (removed again with the zf_rm builtin): a message there means status 2.  EREs found to compile are remembered in
# __regex_match_ok, so the check costs nothing the next time.  No process either way.
typeset -gA __regex_match_ok
zmodload -F zsh/files b:zf_rm 2>/dev/null

__regex_match() {
    emulate -L zsh -o bashrematch -o ksharrays
    local __rxm_rc __rxm_f
    if [[ $1 == -i ]]; then setopt nocasematch; shift; fi
    (( $# >= 2 && $# <= 3 )) || return 2
    [[ -z $3 ]] || shlibs.isvarname "$3" || return 2
    [[ $1 =~ $2 ]] 2>/dev/null
    __rxm_rc=$?
    if (( __rxm_rc == 1 )) && [[ -z ${__regex_match_ok[$2]-} ]]; then
        __rxm_f=${TMPDIR:-/tmp}/.shlibs-regex.$$
        { [[ '' =~ $2 ]] } 2>"$__rxm_f"
        if [[ -s $__rxm_f ]]; then
            __rxm_rc=2
        else
            __regex_match_ok[$2]=1
        fi
        if (( ${+builtins[zf_rm]} )); then zf_rm -f -- "$__rxm_f"; else : >"$__rxm_f"; fi
    fi
    case $__rxm_rc in
        0) [[ -z $3 ]] || shell.retvar "$3" "${BASH_REMATCH[0]}" raw ;;
        1) [[ -z $3 ]] || shell.retvar "$3" "" ;;
        *) return 2 ;;
    esac
    return $__rxm_rc
}
