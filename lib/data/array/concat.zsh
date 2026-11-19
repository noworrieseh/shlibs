. "${SHLIBS_LIB}/data/array/concat"

__data_array_concat() {
    setopt localoptions noksharrays
    (( $# >= 2 )) || return 2
    shlibs.isvarname "$1" || return 2
    local __adc_dst=$1 __adc_src __adc_srcname
    shift
    data.array.isarray "$__adc_dst" || data.array.clear "$__adc_dst" || return 2
    for __adc_src in "$@"; do
        shlibs.isvarname "$__adc_src" || return 2
        data.array.isarray "$__adc_src" || return 1
        __adc_srcname=$__adc_src
        eval "$__adc_dst+=(\"\${(@P)__adc_srcname}\")"
    done
}
