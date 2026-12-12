# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import ext.text.match shell.retvar

# regex.match for ksh93: see the default.  [[ =~ ]] matches with no process and leaves the match in
# ${.sh.match[0]}; -i uses ksh's own ERE pattern with the i option, ~(Ei:ERE), which sets .sh.match when
# it is substituted (${STRING/~(Ei:ERE)/}).  ksh93 gives the same status, 1, for no match and for an ERE
# that does not compile, and prints nothing, so after a 1 the ERE is asked of ext.text.match (the
# default's checker, one process): its 2 means the ERE does not compile.  EREs found to compile are
# remembered in __regex_match_ok (a match proves it too), so a pattern costs that process once at most.
typeset -A __regex_match_ok

__regex_match() {
    local __rxm_i= __rxm_m= __rxm_rc=1
    case ${1:-} in -i) __rxm_i=1; shift ;; esac
    [[ $# -ge 2 && $# -le 3 ]] || return 2
    [[ -z ${3:-} ]] || shlibs.isvarname "$3" || return 2
    if [[ -z $__rxm_i ]]; then
        if [[ $1 =~ $2 ]]; then __rxm_rc=0 __rxm_m=${.sh.match[0]}; fi
    elif [[ $1 == *~(Ei:$2)* ]]; then
        : "${1/~(Ei:$2)/}"
        __rxm_rc=0 __rxm_m=${.sh.match[0]}
    fi
    if (( __rxm_rc == 0 )); then
        __regex_match_ok[$2]=1
    elif [[ -z ${__regex_match_ok[$2]-} ]]; then
        ext.text.match "$2" '' >/dev/null 2>&1
        (( $? < 2 )) || return 2
        __regex_match_ok[$2]=1
    fi
    [[ -z ${3:-} ]] || shell.retvar "$3" "$__rxm_m" raw
    return $__rxm_rc
}
