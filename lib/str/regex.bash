# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import shell.retvar

# str.regex STRING REGEX [OUTVAR]
#
# Match STRING against the extended regular expression REGEX.  On a match the first
# capture group (empty if there is none) is stored in OUTVAR, or printed when OUTVAR is
# left out.  Returns 1 when STRING does not match (OUTVAR is set to empty), 2 for a bad OUTVAR name or a bad REGEX
# ([[ =~ ]] returns 2 for a regex that does not compile).
__str_regex() {
    [[ $1 =~ $2 ]]
    case $? in
        0) ;;
        1) [[ -z $3 ]] || shell.retvar "$3" '' || return 2; return 1 ;;
        *) return 2 ;;
    esac
    shell.retvar "$3" "${BASH_REMATCH[1]-}"
}
