
# See fromstr.  bash and zsh: one printf -v '%d' per character, in the C locale.  bash 3.2 gives a
# byte above 127 as a negative number, so 256 is added back.
shlibs.import array.declare str.words

__bytes_fromstr() {
    [[ $# -eq 2 ]] || return 2
    shlibs.isvarname "$2" || return 2
    local LC_ALL=C __bytes_fromstr_i __bytes_fromstr_v __bytes_fromstr_r=
    for (( __bytes_fromstr_i = 0; __bytes_fromstr_i < ${#1}; __bytes_fromstr_i++ )); do
        printf -v __bytes_fromstr_v '%d' "'${1:$__bytes_fromstr_i:1}"
        (( __bytes_fromstr_v >= 0 )) || __bytes_fromstr_v=$(( __bytes_fromstr_v + 256 ))
        __bytes_fromstr_r="$__bytes_fromstr_r $__bytes_fromstr_v"
    done
    str.words "$__bytes_fromstr_r" "$2"
}
