# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.map.ismap

# See get.  ksh93: one eval reads ${NAME[$KEY]}; KEY is expanded inside the subscript when the eval runs,
# never put in the eval text, so any key is safe.
__data_map_get() {
    data.map.ismap "$1" || return 2
    if [[ -n $3 ]]; then
        shlibs.isvarname "$3" || return 2
        eval "$3=\${$1[\$2]}"
    else
        eval "printf '%s\n' \"\${$1[\$2]}\""
    fi
}
