
# zsh only treats the pattern as a glob if it is written ${~2}.
__str_lstrip() {
    printf '%s\n' "${1##${~2}}"
}
