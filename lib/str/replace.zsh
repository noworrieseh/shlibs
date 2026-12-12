# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import shell.retvar

# See replace.  ${~2}: zsh treats a variable as a glob pattern only when asked to.
__str_replace() {
    local __str_replace_pre __str_replace_s
    [[ $# -eq 3 ]] || return 2
    shlibs.isvarname "$1" || return 2
    [[ -n $2 ]] || return 1
    __str_replace_s=${(P)1}
    case $__str_replace_s in
        *${~2}*) ;;
        *) return 1 ;;
    esac
    __str_replace_pre=${__str_replace_s%%${~2}*}
    __str_replace_s=${__str_replace_s#"$__str_replace_pre"}
    shell.retvar "$1" "$__str_replace_pre$3${__str_replace_s##${~2}}"
}
