
# zsh only treats the pattern as a glob if it is written ${~2}.
__str_lstrip() {
    __shlibs_retvar "$3" "${1##${~2}}"
}
