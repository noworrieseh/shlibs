# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# data.map.clear NAME... (see clear).  bash 4.3+ (clear.zsh sources this file): assigning () empties a
# whole associative array at once.  Every NAME is checked before any is cleared.
# Written for bash 4.3+: an older bash runs the portable default instead.
if shlibs.bashbefore 4 3; then return 1; fi

shlibs.import data.map.ismap
__data_map_clear() {
    [ $# -gt 0 ] || return 2
    local __amc_m
    for __amc_m in "$@"; do data.map.ismap "$__amc_m" || return 2; done
    for __amc_m in "$@"; do [[ -v ${__amc_m}__ro ]] && return 1; done
    for __amc_m in "$@"; do eval "$__amc_m=()"; done
    return 0
}
