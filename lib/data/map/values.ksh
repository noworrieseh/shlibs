# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.map.ismap data.array.fill

# See values.  ksh93: "${NAME[@]}", in the order of "${!NAME[@]}".
__data_map_values() {
    [ $# -ge 1 ] && [ $# -le 2 ] || return 2
    data.map.ismap "$1" || return 2
    if [[ -n ${2-} ]]; then
        eval "data.array.fill \"\$2\" \"\${$1[@]}\""
    else
        eval "(( \${#$1[@]} == 0 )) || printf '%s\n' \"\${$1[@]}\""
    fi
}
