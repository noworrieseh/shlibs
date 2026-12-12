# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import shell.retvar

# fs.path.basename for zsh: see the default file (same options and results).  ${1:t} takes the last
# component, about twice as fast in zsh as the portable loop.
__fs_path_basename() {
    emulate -L zsh
    local __bnz_s= __bnz_v= __bnz_p
    while :; do
        case $1 in
            -s) (( $# >= 2 )) || return 2; __bnz_s=$2; shift 2 ;;
            -v) (( $# >= 2 )) || return 2; __bnz_v=$2; shift 2 ;;
            --) shift; break ;;
            -?*) return 2 ;;
            *)  break ;;
        esac
    done
    [[ -n "$1" ]] || return 1
    if [[ -n "$2" ]]; then
        [[ -z "$__bnz_v" ]] || return 2
        __bnz_v=$2
    fi
    [[ -z "$__bnz_v" ]] || shlibs.isvarname "$__bnz_v" || return 2

    __bnz_p=${1:t}
    [[ -z "$__bnz_p" && "$1" == /* ]] && __bnz_p=/
    if [[ -n "$__bnz_s" && "$__bnz_p" != "$__bnz_s" ]]; then
        __bnz_p=${__bnz_p%"$__bnz_s"}
    fi
    shell.retvar "$__bnz_v" "$__bnz_p"
}
