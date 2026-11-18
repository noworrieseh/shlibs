
# See valid.  zsh: one expansion tests every element at once: ${A:#PATTERN} drops the elements that
# match PATTERN, the numbers 0 to 255 written without leading zeros, so A is a byte array when
# nothing is left.  No loop and no join: a 16 KB array takes about 2 ms.  An absent array is
# empty; a scalar counts as one element, as in the default.

__data_bytes_valid() {
    shlibs.isvarname "$1" || return 2
    setopt localoptions noksharrays
    local -a __dbv_b
    if [[ -n ${(tP)1} ]]; then
        __dbv_b=("${(@)${(@P)1}:#(0|[1-9]|[1-9][0-9]|1[0-9][0-9]|2[0-4][0-9]|25[0-5])}")
        (( ${#__dbv_b} == 0 )) || return 1
    fi
    if [[ -n ${2-} ]]; then
        shlibs.isvarname "$2" || return 2
        if [[ -n ${(tP)1} ]]; then
            : ${(P)2::=${(j: :)${(@P)1}}}
        else
            : ${(P)2::=}
        fi
    fi
}

# __data_bytes_valid_fmt NAME FORMAT WIDTH   (for tohex.zsh and write.zsh) as in valid.bash: every
# element through one printf FORMAT into __data_bytes_valid_out, status 1 unless NAME is a byte
# array.  Here the full check is as cheap as a partial one, so it is data.bytes.valid's.
__data_bytes_valid_fmt() {
    __data_bytes_valid_out=
    __data_bytes_valid "$1" || return
    setopt localoptions noksharrays
    [[ -z ${(tP)1} ]] || (( ${#${(@P)1}} == 0 )) || printf -v __data_bytes_valid_out "$2" "${(@P)1}"
}
