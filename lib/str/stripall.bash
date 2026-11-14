
# bash 4+: pattern substitution is built in.  ${1//$2} has none of the anchor trouble of ${1/$2}: a
# # or % after // is literal.
__str_stripall() {
    __shlibs_retvar "$3" "${1//$2}"
}
