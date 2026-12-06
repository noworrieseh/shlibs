# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See ismap (NAME...: every NAME must be a map).  zsh: the (t) type flag is "association",
# "association-local" ..., no process.
__data_map_ismap() {
    (( $# > 0 )) || return 2
    local __ami_n __ami_r=0
    for __ami_n in "$@"; do
        shlibs.isvarname "$__ami_n" || return 2
        [[ ${(tP)__ami_n} == association* ]] || __ami_r=1
    done
    return $__ami_r
}
