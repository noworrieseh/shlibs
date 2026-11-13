
# str.regex STRING REGEX [OUTVAR]
#
# Match STRING against the extended regular expression REGEX.  On a match the first
# capture group (empty if there is none) is stored in OUTVAR, or printed when OUTVAR is
# left out.  Returns 1 when STRING does not match, 2 for a bad OUTVAR name.
__str_regex() {
    [[ $1 =~ $2 ]] || return 1
    __shlibs_retvar "$3" "${BASH_REMATCH[1]-}"
}
