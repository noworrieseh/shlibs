# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# data.array.get_fast NAME INDEX [OUTVAR] (see get_fast).  bash 3.2 on: one eval, no checks.
__data_array_get_fast() {
    if [[ -n $3 ]]; then
        eval "printf -v \"\$3\" '%s' \"\${$1[\$2]}\""
    else
        eval "printf '%s\n' \"\${$1[\$2]}\""
    fi
}
