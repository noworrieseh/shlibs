# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# cmd.head for zsh: the front end of the default file, with __cmd_head_one in builtins.  A file of
# up to 1 MB is sliced from ${mapfile[FILE]} (zsh/mapfile); a larger one, or stdin, is read on fd 3
# (sysread for bytes).
shlibs.base

zmodload -F zsh/mapfile p:mapfile 2>/dev/null
zmodload -F zsh/stat b:zstat 2>/dev/null
zmodload -F zsh/system b:sysread 2>/dev/null

__cmd_head_one() {
    emulate -L zsh
    setopt no_multibyte     # -c counts bytes: without this, ${#s} and s[i,j] count characters in a UTF-8 locale
    local __chd_line __chd_data
    local -i __chd_i=0 __chd_size=0
    local -a __chd_lines
    typeset -g __chd_o=
    if [[ $3 != - ]] && (( ${+mapfile} && ${+builtins[zstat]} )); then
        zstat -A __chd_size +size -- "$3" 2>/dev/null
    fi
    if (( __chd_size > 0 && __chd_size <= 1048576 )); then
        __chd_data=${mapfile[$3]}
        if [[ $1 == n ]]; then
            __chd_lines=( "${(@f)__chd_data}" )
            [[ $__chd_data == *$'\n' ]] && __chd_lines[-1]=()
            (( $2 > 0 && ${#__chd_lines} > 0 )) || return 0
            __chd_o=${(F)__chd_lines[1,$2]}
            # the last line taken had a newline unless it is the file's unterminated last line
            if (( ${#__chd_lines} > $2 )) || [[ $__chd_data == *$'\n' ]]; then
                __chd_o+=$'\n'
            fi
        else
            (( $2 > 0 )) && __chd_o=${__chd_data[1,$2]}
        fi
        return 0
    fi
    if [[ $3 != - ]]; then exec 3<"$3"; else exec 3<&0; fi
    if [[ $1 == n ]]; then
        while (( __chd_i < $2 )) && IFS= read -r __chd_line <&3; do
            __chd_o+=$__chd_line$'\n'
            ((__chd_i++))
        done
        (( __chd_i < $2 )) && [[ -n $__chd_line ]] && __chd_o+=$__chd_line
    elif (( $2 > 0 )); then
        if (( ${+builtins[sysread]} )); then
            sysread -s "$2" -i 3 __chd_o
        else
            IFS= read -r -k "$2" -u 3 __chd_o
        fi
    fi
    exec 3<&-
    return 0
}
