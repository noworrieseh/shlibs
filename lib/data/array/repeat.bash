# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray
shlibs.import data.array._int

# data.array.repeat NAME COUNT VALUE   (see repeat)  bash, bash 3 and zsh (repeat.zsh
# source this file): the copies are built in a local array and assigned at once.
__data_array_repeat() {
    [ $# -eq 3 ] || return 2
    data.array.isarray "$1" || return 2
    case $2 in ''|*[!0123456789]*) return 2 ;; esac
    local -a __data_array_repeat_a
    local __data_array_repeat_i __data_array_repeat_n
    __data_array_int "$2" __data_array_repeat_n || return 2      # leading zeros; 10 digits or more is refused
    __data_array_repeat_a=()
    for (( __data_array_repeat_i = 0; __data_array_repeat_i < __data_array_repeat_n; __data_array_repeat_i++ )); do
        __data_array_repeat_a+=("$3")
    done
    eval "$1=(\"\${__data_array_repeat_a[@]}\")"
}
