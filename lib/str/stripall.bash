
# bash 4+: pattern substitution is built in.  ${1//$2} has none of the anchor trouble of ${1/$2}: a
# # or % after // is literal.
# Written for bash 4.3+: an older bash runs the portable default instead.
#if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/str/stripall"; return; fi
if shlibs.bashbefore 4 3; then return 1; fi

__str_stripall() {
    shlibs.retvar "$3" "${1//$2}"
}
