# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# cmd.tail for zsh: the front end of the default file, with __cmd_tail_one in builtins.  A file of
# up to 1 MB is sliced from ${mapfile[FILE]} (zsh/mapfile); a larger one, or stdin, is read on fd 3.
shlibs.base

zmodload -F zsh/mapfile p:mapfile 2>/dev/null
zmodload -F zsh/stat b:zstat 2>/dev/null

__cmd_tail_one() {
    emulate -L zsh
    setopt no_multibyte     # -c counts bytes: without this, ${#s} and s[i,j] count characters in a UTF-8 locale
    local __ctl_data __ctl_line
    local -i __ctl_size=0
    local -a __ctl_lines
    typeset -g __ctl_o=
    if [[ $4 != - ]] && (( ${+mapfile} && ${+builtins[zstat]} )); then
        zstat -A __ctl_size +size -- "$4" 2>/dev/null
    fi
    if (( __ctl_size > 0 && __ctl_size <= 1048576 )); then
        __ctl_data=${mapfile[$4]}
    else
        if [[ $4 != - ]]; then exec 3<"$4"; else exec 3<&0; fi
        # read everything, keeping trailing newlines (a command substitution would drop them)
        IFS= read -r -d '' -u 3 __ctl_data
        exec 3<&-
    fi
    if [[ $1 == c ]]; then
        if [[ -n $3 ]]; then
            __ctl_o=${__ctl_data[$2 > 0 ? $2 : 1,-1]}
        elif (( $2 > 0 )); then
            # zsh does not clamp a negative start that is past the beginning
            local -i __ctl_st=$(( ${#__ctl_data} - $2 + 1 ))
            (( __ctl_st >= 1 )) || __ctl_st=1
            __ctl_o=${__ctl_data[__ctl_st,-1]}
        fi
        return 0
    fi
    [[ -n $__ctl_data ]] || return 0
    __ctl_lines=( "${(@f)__ctl_data}" )
    [[ $__ctl_data == *$'\n' ]] && __ctl_lines[-1]=()
    if [[ -n $3 ]]; then
        __ctl_lines=( "${(@)__ctl_lines[$2 > 0 ? $2 : 1,-1]}" )
    elif (( $2 > 0 )); then
        local -i __ctl_ls=$(( ${#__ctl_lines} - $2 + 1 ))
        (( __ctl_ls >= 1 )) || __ctl_ls=1
        __ctl_lines=( "${(@)__ctl_lines[__ctl_ls,-1]}" )
    else
        __ctl_lines=()
    fi
    (( ${#__ctl_lines} )) || return 0
    __ctl_o=${(F)__ctl_lines}
    [[ $__ctl_data == *$'\n' ]] && __ctl_o+=$'\n'
    return 0
}
