# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import shell.retvar

# fs.path.expanduser for zsh: see the default file (same results).  zsh's own ~user expansion is used,
# as in the default, but an unknown user is an error in zsh rather than a word left as it is, so the
# eval runs in a { } always { } block that clears the error (TRY_BLOCK_ERROR=0).  $userdirs is not
# used: on macOS it lists only the users in /etc/passwd, not those from Directory Services.  The
# name is checked against the portable user-name characters before it reaches eval.
__fs_path_expanduser() {
    emulate -L zsh
    [[ -n "$1" ]] || return 1
    [[ -z "$2" ]] || shlibs.isvarname "$2" || return 2
    local __pxz_r=$1 __pxz_u __pxz_h= __pxz_rc=0
    case $1 in
        '~')   __pxz_r=$HOME ;;
        '~/'*) __pxz_r=$HOME/${1#\~/} ;;
        '~'*)
            __pxz_u=${1#\~}; __pxz_u=${__pxz_u%%/*}
            case $__pxz_u in
                -*|*[^abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789._-]*) __pxz_rc=1 ;;
                *)  { eval "__pxz_h=~$__pxz_u" 2>/dev/null } always { TRY_BLOCK_ERROR=0 }
                    if [[ -n "$__pxz_h" && "$__pxz_h" != \~* ]]; then
                        __pxz_r=$__pxz_h${1#\~$__pxz_u}
                    else
                        __pxz_rc=1
                    fi ;;
            esac ;;
    esac
    shell.retvar "$2" "$__pxz_r" || return
    return $__pxz_rc
}
