# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import shell.retvar

# fs.path.dirname for zsh: see the default file (same options and results).  ${1:h} drops the last
# component, about twice as fast in zsh as the portable loop.
__fs_path_dirname() {
    emulate -L zsh
    local __dnz_v= __dnz_p
    while :; do
        case $1 in
            -v) (( $# >= 2 )) || return 2; __dnz_v=$2; shift 2 ;;
            --) shift; break ;;
            -?*) return 2 ;;
            *)  break ;;
        esac
    done
    [[ -n "$1" ]] || return 1
    if [[ -n "$2" ]]; then
        [[ -z "$__dnz_v" ]] || return 2
        __dnz_v=$2
    fi
    [[ -z "$__dnz_v" ]] || shlibs.isvarname "$__dnz_v" || return 2

    if [[ "$1" == */* ]]; then
        __dnz_p=${1:h}
        # //a gives "//"; POSIX allows it, but make it match the other shells
        [[ "$__dnz_p" == //* && -z "${__dnz_p//\//}" ]] && __dnz_p=/
    else
        __dnz_p=.
    fi
    shell.retvar "$__dnz_v" "$__dnz_p"
}
