
# See read.
shlibs.import array.declare str.words

__bytes_read_piece() {
    # append the byte values of $1 to __bytes_read_r
    local __bytes_read_i __bytes_read_v
    for (( __bytes_read_i = 0; __bytes_read_i < ${#1}; __bytes_read_i++ )); do
        printf -v __bytes_read_v '%d' "'${1:$__bytes_read_i:1}"
        (( __bytes_read_v >= 0 )) || __bytes_read_v=$(( __bytes_read_v + 256 ))
        __bytes_read_r="$__bytes_read_r $__bytes_read_v"
    done
}

__bytes_read() {
    [[ $# -eq 2 ]] || return 2
    shlibs.isvarname "$2" || return 2
    [[ -r $1 && ! -d $1 ]] || return 1
    local LC_ALL=C __bytes_read_c __bytes_read_r=
    while IFS= read -r -d '' __bytes_read_c; do
        __bytes_read_piece "$__bytes_read_c"
        __bytes_read_r="$__bytes_read_r 0"
    done <"$1"
    __bytes_read_piece "$__bytes_read_c"
    str.words "$__bytes_read_r" "$2"
}
