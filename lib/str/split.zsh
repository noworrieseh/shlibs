# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

shlibs.import data.array.clear data.array.append

# str.split STRING DELIMITER [ARRAYVAR] (see split).  zsh: its own splitting,
# "${(@ps:DELIMITER:)STRING}", which keeps empty parts and a trailing one and takes DELIMITER as
# literal text of any length; one step, linear.
__str_split() {
    [ $# -lt 3 ] || data.array.isarray "$3" || return 2   # a data.array made by global or local
    emulate -L zsh
    [[ -z $3 ]] || shlibs.isvarname "$3" || return 2
    local -a __sps_parts
    if [[ -z $2 ]]; then
        __sps_parts=("$1")
    else
        __sps_parts=("${(@ps:$2:)1}")
    fi
    if [[ -z $3 ]]; then
        printf '%s\n' "${__sps_parts[@]}"
        return 0
    fi
    data.array.clear "$3"
    data.array.append "$3" "${__sps_parts[@]}"
}
