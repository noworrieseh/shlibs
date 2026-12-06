# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray
if shlibs.bashbefore 4 3; then return 1; fi

shlibs.import shlibs.isvarname m.fix.toword

__data_bytes_fromwords() {
    data.array.isarray "$2" || return 2
    [ $# -ge 2 ] || return 2
    case $1 in 4|8) ;; *) return 2 ;; esac
    shlibs.isvarname "$2" || return 2
    local __dbfw_width=$1 __dbfw_end=be __dbfw_v __dbfw_s
    local -a __dbfw_o=()
    local -n __data_bytes_fromwords_ref=$2
    case ${3:-} in
        be|le) __dbfw_end=$3; shift 3 ;;
        *) shift 2 ;;
    esac
    for __dbfw_v do
        # a negative decimal is an i64 word; the rest, including unsigned values above 2^63-1,
        # are u64 words.  The word is read as a bare name below: bash and zsh keep -2^63 as an
        # expression, and expand it only when the name is used inside arithmetic.
        case $__dbfw_v in
            -*) m.fix.toword i64 "$__dbfw_v" __dbfw_v || return 2 ;;
            *)  m.fix.toword u64 "$__dbfw_v" __dbfw_v || return 2 ;;
        esac
        if (( __dbfw_width == 4 )); then
            (( __dbfw_v = __dbfw_v & 0xffffffff ))
        fi
        if [[ $__dbfw_end == be ]]; then
            for ((__dbfw_s = 8 * (__dbfw_width - 1); __dbfw_s >= 0; __dbfw_s -= 8)); do
                __dbfw_o+=("$(( (__dbfw_v >> __dbfw_s) & 255 ))")
            done
        else
            for ((__dbfw_s = 0; __dbfw_s < 8 * __dbfw_width; __dbfw_s += 8)); do
                __dbfw_o+=("$(( (__dbfw_v >> __dbfw_s) & 255 ))")
            done
        fi
    done
    __data_bytes_fromwords_ref=("${__dbfw_o[@]}")
}
