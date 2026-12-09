# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See get_fast.  ksh93: get without its checks.
__data_map_get_fast() {
    if [[ -n $3 ]]; then
        eval "$3=\${$1[\$2]}"
    else
        eval "printf '%s\n' \"\${$1[\$2]}\""
    fi
}
