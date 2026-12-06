# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

__shlibs_retvar() {
    if [[ -n "$1" ]]; then
        # typeset aborts a non-interactive zsh on a bad name, so check it first
        shlibs.isvarname "$1" || return 2
        typeset -g "$1=$2"
    elif [[ -n "$3" ]]; then
        printf '%s' "$2"
    else
        printf '%s\n' "$2"
    fi
}
