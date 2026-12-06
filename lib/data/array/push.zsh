# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# data.array.push NAME VALUE...   zsh: ksh_arrays gives the 0-based subscripts the reverse loop
# needs, and the caller's options are restored when the function returns.
__data_array_push() {
    [ $# -ge 1 ] || return 2
    emulate -L zsh
    setopt localoptions ksh_arrays
    data.array.isarray "$1" || return 2
    local __data_array_push_name=$1
    shift
    [ $# -gt 0 ] || return 0
    local -a __data_array_push_vals=("$@") __data_array_push_front=()
    local __data_array_push_i=$#
    while [ "$__data_array_push_i" -gt 0 ]; do
        __data_array_push_i=$((__data_array_push_i - 1))
        __data_array_push_front+=("${__data_array_push_vals[__data_array_push_i]}")
    done
    # ${${name}[@]}, not ${$name[@]}: in zsh the latter reads $name[@] as a subscript.
    eval "$__data_array_push_name=(\"\${__data_array_push_front[@]}\" \"\${${__data_array_push_name}[@]}\")"
}
