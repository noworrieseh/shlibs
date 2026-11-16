
# See read.
shlibs.import data.array.global str.words

__data_bytes_read_piece() {
    # append the byte values of $1 to __data_bytes_read_r
    local __data_bytes_read_i __data_bytes_read_v
    for (( __data_bytes_read_i = 0; __data_bytes_read_i < ${#1}; __data_bytes_read_i++ )); do
        printf -v __data_bytes_read_v '%d' "'${1:$__data_bytes_read_i:1}"
        (( __data_bytes_read_v >= 0 )) || __data_bytes_read_v=$(( __data_bytes_read_v + 256 ))
        __data_bytes_read_r="$__data_bytes_read_r $__data_bytes_read_v"
    done
}

__data_bytes_read() {
    [[ $# -eq 2 ]] || return 2
    shlibs.isvarname "$2" || return 2
    [[ -r $1 && ! -d $1 ]] || return 1
    local LC_ALL=C __data_bytes_read_c __data_bytes_read_r=
    while IFS= read -r -d '' __data_bytes_read_c; do
        __data_bytes_read_piece "$__data_bytes_read_c"
        __data_bytes_read_r="$__data_bytes_read_r 0"
    done <"$1"
    __data_bytes_read_piece "$__data_bytes_read_c"
    str.words "$__data_bytes_read_r" "$2"
}
