# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import shell.retvar

# regex.match for bash: see the default.  [[ =~ ]] matches with the C library's regcomp (the same EREs
# as grep -E), with no process; -i turns on nocasematch for the one test and puts it back.  An ERE
# that does not compile makes [[ ]] return 2.
__regex_match() {
    local __rxm_i=0 __rxm_re __rxm_rc __rxm_nc=0
    if [[ $1 == -i ]]; then __rxm_i=1; shift; fi
    (( $# >= 2 && $# <= 3 )) || return 2
    [[ -z $3 ]] || shlibs.isvarname "$3" || return 2
    __rxm_re=$2
    if (( __rxm_i )); then
        shopt -q nocasematch && __rxm_nc=1
        shopt -s nocasematch
    fi
    [[ $1 =~ $__rxm_re ]]
    __rxm_rc=$?
    (( __rxm_i && ! __rxm_nc )) && shopt -u nocasematch
    case $__rxm_rc in
        0) [[ -z $3 ]] || shell.retvar "$3" "${BASH_REMATCH[0]}" raw ;;
        1) [[ -z $3 ]] || shell.retvar "$3" "" ;;
        *) return 2 ;;
    esac
    return $__rxm_rc
}
