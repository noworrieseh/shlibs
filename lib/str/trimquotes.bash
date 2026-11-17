
# bash and zsh: pattern substitution is built in.
# Written for bash 4.3+: an older bash runs the portable default instead.
#if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/str/trimquotes"; return; fi
if shlibs.bashbefore 4 3; then return 1; fi

__str_trimquotes() {
    : "${1//\'}"
    shlibs.retvar "$2" "${_//\"}"
}
