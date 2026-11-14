
# See random.
shlibs.import array.declare str.words

__bytes_random() {
    [[ $# -eq 2 ]] || return 2
    case $1 in ''|*[!0123456789]*) return 2 ;; esac
    shlibs.isvarname "$2" || return 2
    local LC_ALL=C __bytes_random_n=$((10#$1)) __bytes_random_c __bytes_random_i __bytes_random_v __bytes_random_r=
    if (( __bytes_random_n > 0 )); then
        [[ -r /dev/urandom ]] || return 1
        while (( __bytes_random_n > 0 )); do
            IFS= read -r -d '' -n "$__bytes_random_n" __bytes_random_c || return 1
            for (( __bytes_random_i = 0; __bytes_random_i < ${#__bytes_random_c}; __bytes_random_i++ )); do
                printf -v __bytes_random_v '%d' "'${__bytes_random_c:$__bytes_random_i:1}"
                (( __bytes_random_v >= 0 )) || __bytes_random_v=$(( __bytes_random_v + 256 ))
                __bytes_random_r="$__bytes_random_r $__bytes_random_v"
            done
            __bytes_random_n=$(( __bytes_random_n - ${#__bytes_random_c} ))
            if (( __bytes_random_n > 0 )); then
                # read stopped before the count: at a NUL
                __bytes_random_r="$__bytes_random_r 0"
                __bytes_random_n=$(( __bytes_random_n - 1 ))
            fi
        done </dev/urandom
    fi
    str.words "$__bytes_random_r" "$2"
}
