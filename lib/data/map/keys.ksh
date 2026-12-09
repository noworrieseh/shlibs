# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.map.ismap data.array.fill

# See keys.  ksh93: "${!NAME[@]}" (ksh93 lists them sorted; the order is not part of the API).
__data_map_keys() {
    [ $# -ge 1 ] && [ $# -le 2 ] || return 2
    data.map.ismap "$1" || return 2
    if [[ -n ${2-} ]]; then
        eval "data.array.fill \"\$2\" \"\${!$1[@]}\""
    else
        eval "(( \${#$1[@]} == 0 )) || printf '%s\n' \"\${!$1[@]}\""
    fi
}
