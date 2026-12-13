# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray
shlibs.import data.array.clear data.array.local
shlibs.import data.array.append

# env.names [OUT] for zsh: see the default (without OUT the names are printed, one per line).
# $parameters (zsh/parameter) maps each name to its type; the exported ones contain "export".  (o) sorts
# the names.
zmodload zsh/parameter 2>/dev/null
__env_names() {
    [ $# -le 1 ] || return 2
    if [ $# -eq 1 ]; then
        data.array.isarray "$1" || return 2
    fi
    emulate -L zsh
    if (( $# )); then
        shlibs.isvarname "$1" || return 2
    fi
    data.array.local __enm_n
    __enm_n=( ${(ko)parameters[(R)*export*]} )
    if (( ! $# )); then
        if (( ${#__enm_n} )); then print -rl -- "${__enm_n[@]}"; fi
        return 0
    fi
    data.array.clear "$1"
    (( ${#__enm_n} )) || return 0
    data.array.append "$1" "${__enm_n[@]}"
}
