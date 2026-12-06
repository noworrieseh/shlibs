# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import str.isdigit

# zsh: the zsh/datetime module's strftime formats the time without a process.
zmodload -F zsh/datetime b:strftime p:EPOCHSECONDS 2>/dev/null

__time_format_impl() {
    [ -z "$3" ] || shlibs.isvarname "$3" || return 2
    local __tf_e
    case $1 in
        '') __tf_e=${EPOCHSECONDS:-0} ;;
        *)
            str.isdigit "${1#-}" || return 2
            __tf_e=$1
            ;;
    esac
    if [ -n "$3" ]; then
        if [ "$4" = 1 ]; then
            TZ=UTC0 strftime -s "$3" "$2" "$__tf_e"
        else
            strftime -s "$3" "$2" "$__tf_e"
        fi
    else
        if [ "$4" = 1 ]; then
            TZ=UTC0 strftime "$2" "$__tf_e"
        else
            strftime "$2" "$__tf_e"
        fi
    fi
}

__time_format() {
    __time_format_impl "$1" "$2" "$3" 0
}
