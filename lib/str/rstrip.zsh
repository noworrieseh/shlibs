
# zsh only treats the pattern as a glob if it is written ${~2}.
__str_rstrip() {
    printf '%s\n' "${1%%${~2}}"
}
