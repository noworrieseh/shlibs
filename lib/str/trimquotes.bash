
# bash and zsh: pattern substitution is built in.
__str_trimquotes() {
    : "${1//\'}"
    printf '%s\n' "${_//\"}"
}
