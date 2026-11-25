shlibs.import data.array.isarray

# See read.  bash (3.2 to 5.x): read -r -d '' in the C locale, without a process: each NUL ends a
# piece and stands for a 0.  The bytes are appended to a local array, which is assigned once (a
# string built up and split at the end grew slower with the square of the size: 16 KB took 2.5 s).
# bash 3.2 gives a byte above 127 as a negative number, so 256 is added back.

__data_bytes_read() {
    data.array.isarray "$2" || return 2   # a data.array made by data.array.global or data.array.local
    [[ $# -eq 2 ]] || return 2
    shlibs.isvarname "$2" || return 2
    [[ -r $1 && ! -d $1 ]] || return 1
    local LC_ALL=C __dbr_c __dbr_v __dbr_last=0
    local -i __dbr_i __dbr_n
    local -a __dbr_o=()
    while :; do
        IFS= read -r -d '' __dbr_c || __dbr_last=1
        __dbr_n=${#__dbr_c}
        for (( __dbr_i = 0; __dbr_i < __dbr_n; __dbr_i++ )); do
            printf -v __dbr_v '%d' "'${__dbr_c:__dbr_i:1}"
            (( __dbr_v >= 0 )) || __dbr_v=$(( __dbr_v + 256 ))
            __dbr_o+=("$__dbr_v")
        done
        (( __dbr_last )) && break
        __dbr_o+=(0)
    done <"$1"
    eval "$2=(\"\${__dbr_o[@]}\")"
}
