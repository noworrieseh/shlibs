
# zsh only treats the pattern as a glob if it is written ${~2}.
__str_lstrip() {
    shlibs.retvar "$3" "${1##${~2}}"
}
