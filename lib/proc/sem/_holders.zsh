# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# proc.sem's records for zsh: the default, with a glob that gives nothing for an empty PATH.holders ((N), nullglob for this
# pattern only) instead of stopping the script.
shlibs.base

__proc_sem_giveback() {
    local __psc_f
    [[ -d $1.holders ]] || return 0
    for __psc_f in "$1.holders"/*(N); do
        __proc_sem_giveone "$1" "$__psc_f"
    done
    return 0
}
