shlibs.import data.array.isarray

# See random.
shlibs.import data.array.global str.words

__data_bytes_random() {
    data.array.isarray "$2" || return 2   # a data.array made by data.array.global or data.array.local
    [[ $# -eq 2 ]] || return 2
    case $1 in ''|*[!0123456789]*) return 2 ;; esac
    shlibs.isvarname "$2" || return 2
    local LC_ALL=C __data_bytes_random_n=$((10#$1)) __data_bytes_random_c __data_bytes_random_i __data_bytes_random_v __data_bytes_random_r=
    if (( __data_bytes_random_n > 0 )); then
        [[ -r /dev/urandom ]] || return 1
        while (( __data_bytes_random_n > 0 )); do
            IFS= read -r -d '' -n "$__data_bytes_random_n" __data_bytes_random_c || return 1
            for (( __data_bytes_random_i = 0; __data_bytes_random_i < ${#__data_bytes_random_c}; __data_bytes_random_i++ )); do
                printf -v __data_bytes_random_v '%d' "'${__data_bytes_random_c:$__data_bytes_random_i:1}"
                (( __data_bytes_random_v >= 0 )) || __data_bytes_random_v=$(( __data_bytes_random_v + 256 ))
                __data_bytes_random_r="$__data_bytes_random_r $__data_bytes_random_v"
            done
            __data_bytes_random_n=$(( __data_bytes_random_n - ${#__data_bytes_random_c} ))
            if (( __data_bytes_random_n > 0 )); then
                # read stopped before the count: at a NUL
                __data_bytes_random_r="$__data_bytes_random_r 0"
                __data_bytes_random_n=$(( __data_bytes_random_n - 1 ))
            fi
        done </dev/urandom
    fi
    str.words "$__data_bytes_random_r" "$2"
}
