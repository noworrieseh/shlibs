# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# cmd.head for bash (and bash 3): the front end of the default file, with __cmd_head_one in builtins:
# a read loop for lines, read -N for bytes, in the C locale so a byte is a byte.
shlibs.base

__cmd_head_one() {
    local __chd_lc=${LC_ALL-} LC_ALL=C __chd_line
    local -i __chd_i=0
    __chd_o=
    if [[ $3 != - ]]; then
        exec 3<"$3"
    else
        exec 3<&0
    fi
    if [[ $1 == n ]]; then
        while (( __chd_i < $2 )) && IFS= read -r __chd_line <&3; do
            __chd_o+=$__chd_line$'\n'
            ((__chd_i++))
        done
        if (( __chd_i < $2 )) && [[ -n $__chd_line ]]; then
            __chd_o+=$__chd_line
        fi
    elif (( $2 > 0 )); then
        IFS= read -r -d '' -n "$2" __chd_o <&3
    fi
    exec 3<&-
    LC_ALL=$__chd_lc
}
