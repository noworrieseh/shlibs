# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# data.array.unshift NAME VALUE...   insert the elements at the front, in the order given
__data_array_unshift() {
    [ $# -ge 1 ] || return 2
    data.array.isarray "$1" || return 2
    local __data_array_unshift_n=$1
    shift
    [ $# -gt 0 ] || return 0
    # ${${name}[@]}, not ${$name[@]}: in zsh the latter reads $name[@] as a subscript
    eval "$__data_array_unshift_n=(\"\$@\" \"\${${__data_array_unshift_n}[@]}\")"
}
