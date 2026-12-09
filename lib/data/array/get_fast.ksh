# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See get_fast.  ksh93: one eval, nothing checked (INDEX and OUTVAR come from the caller's own code).
__data_array_get_fast() {
    if [[ -n $3 ]]; then
        eval "$3=\${$1[\$2]}"
    else
        eval "printf '%s\n' \"\${$1[\$2]}\""
    fi
}
