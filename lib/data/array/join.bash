# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray shell.retvar

# data.array.join NAME SEPARATOR [OUTVAR]   the elements joined with SEPARATOR, in OUTVAR or printed
#
# An empty or one-character SEPARATOR is joined by the shell in one expansion, "${NAME[*]}" with
# IFS=SEPARATOR (__data_array_join_ifs, so that IFS changes only there).  Appending element by
# element copies the whole result each time: 700 elements of 2 KB took bash 3.2 2.7 s that way (8.8 s
# in a UTF-8 locale).  A longer SEPARATOR is not the first character of any IFS, so it keeps the loop.
__data_array_join_ifs() {
    local IFS=$2
    eval "$3=\"\${$1[*]}\""
}

__data_array_join() {
    [ $# -ge 2 ] && [ $# -le 3 ] || return 2
    data.array.isarray "$1" || return 2
    if [ "${#2}" -le 1 ]; then
        local __data_array_join_r=
        __data_array_join_ifs "$1" "$2" __data_array_join_r
        shell.retvar "$3" "$__data_array_join_r"
        return
    fi
    local -a __data_array_join_a
    local __data_array_join_s=$2 __data_array_join_r= __data_array_join_e __data_array_join_first=1
    eval "__data_array_join_a=(\"\${$1[@]}\")"
    for __data_array_join_e in "${__data_array_join_a[@]}"; do
        if [ "$__data_array_join_first" = 1 ]; then
            __data_array_join_r=$__data_array_join_e
            __data_array_join_first=0
        else
            __data_array_join_r=$__data_array_join_r$__data_array_join_s$__data_array_join_e
        fi
    done
    shell.retvar "$3" "$__data_array_join_r"
}
