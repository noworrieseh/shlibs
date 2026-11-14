
# bash and zsh: pattern substitution is built in.
__str_trimquotes() {
    : "${1//\'}"
    __shlibs_retvar "$2" "${_//\"}"
}
