# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See printf.  bash: printf -v, in the C locale (the caller's LC_ALL comes back on return).  The --
# keeps a FORMAT that starts with - from being read as an option.
#
# bash older than 4.3 (bash 3.2 has printf -v, but gives the value of a byte above 127 ('c) as a
# negative number): a call with any argument that starts with ' or " goes to the shell-code
# formatter in the default file, which reads 'c from its byte table.  An empty FORMAT leaves the
# variable as it was in bash 3.2, so it is emptied here.
if shlibs.bashbefore 4 3; then
    shlibs.base
    SHLIBS_ALIAS=__shlibs_printf
    __shlibs_printf() {
        [[ $# -ge 2 ]] || return 2
        local __shlibs_printf_a
        for __shlibs_printf_a in "${@:3}"; do
            case $__shlibs_printf_a in
                [\'\"]?*)
                    __shlibs_printf_sh "$@"
                    return
                    ;;
            esac
        done
        local __shlibs_printf_lc=${LC_ALL-} __shlibs_printf_rc=0   # for bash 3.2.0: assigned back below
        local LC_ALL=C
        if [[ -z $1 ]]; then
            printf -- "${@:2}" || __shlibs_printf_rc=$?
        elif ! shlibs.isvarname "$1"; then
            __shlibs_printf_rc=2
        elif [[ -z $2 ]]; then
            printf -v "$1" '%s' ''
        else
            printf -v "$1" -- "${@:2}" || __shlibs_printf_rc=$?
        fi
        LC_ALL=$__shlibs_printf_lc
        return $__shlibs_printf_rc
    }
else
    __shlibs_printf() {
        [[ $# -ge 2 ]] || return 2
        local LC_ALL=C
        if [[ -z $1 ]]; then
            printf -- "${@:2}"
            return
        fi
        shlibs.isvarname "$1" || return 2
        printf -v "$1" -- "${@:2}"
    }
fi
