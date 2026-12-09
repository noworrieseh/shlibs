# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.map.ismap

# See clear.  ksh93: unset and typeset -A again.
__data_map_clear() {
    [ $# -gt 0 ] || return 2
    for __dmcl_m in "$@"; do data.map.ismap "$__dmcl_m" || return 2; done
    for __dmcl_m in "$@"; do [[ -v ${__dmcl_m}__ro ]] && return 1; done
    for __dmcl_m in "$@"; do
        unset "$__dmcl_m"
        typeset -A "$__dmcl_m"
    done
    return 0
}
