
# See reverse.  zsh: split into characters, reverse the list, join (the @ keeps the inner results
# arrays inside the double quotes).
__str_reverse() {
    __shlibs_retvar "$2" "${(j::)${(@Oa)${(@s::)1}}}"
}
