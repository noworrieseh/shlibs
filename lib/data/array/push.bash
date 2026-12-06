# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# data.array.push NAME VALUE...   push VALUE... onto the front of NAME, one at a time: the last
# VALUE ends up at index 0 (the top of the stack) and the old elements move up.
__data_array_push() {
    [ $# -ge 1 ] || return 2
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
