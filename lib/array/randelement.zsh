
# See randelement.
__array_randelement() {
    emulate -L zsh
    case $1 in ''|[0-9]*|*[!A-Za-z0-9_]*) return 2 ;; esac
    local -a __array_rand_a
    eval "__array_rand_a=(\"\${(@)$1}\")"
    if (( ${#__array_rand_a} == 0 )); then
        [[ -n $2 ]] && __shlibs_retvar "$2" ""
        return 1
    fi
    __shlibs_retvar "$2" "${__array_rand_a[RANDOM % ${#__array_rand_a} + 1]}"
}
