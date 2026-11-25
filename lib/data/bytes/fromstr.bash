shlibs.import data.array.isarray

# See fromstr.  bash and zsh: one printf -v '%d' per character, in the C locale.  bash 3.2 gives a
# byte above 127 as a negative number, so 256 is added back.
shlibs.import data.array.global str.words

__data_bytes_fromstr() {
    data.array.isarray "$2" || return 2   # a data.array made by data.array.global or data.array.local
    [[ $# -eq 2 ]] || return 2
    shlibs.isvarname "$2" || return 2
    local LC_ALL=C __data_bytes_fromstr_i __data_bytes_fromstr_v __data_bytes_fromstr_r=
    for (( __data_bytes_fromstr_i = 0; __data_bytes_fromstr_i < ${#1}; __data_bytes_fromstr_i++ )); do
        printf -v __data_bytes_fromstr_v '%d' "'${1:$__data_bytes_fromstr_i:1}"
        (( __data_bytes_fromstr_v >= 0 )) || __data_bytes_fromstr_v=$(( __data_bytes_fromstr_v + 256 ))
        __data_bytes_fromstr_r="$__data_bytes_fromstr_r $__data_bytes_fromstr_v"
    done
    str.words "$__data_bytes_fromstr_r" "$2"
}
