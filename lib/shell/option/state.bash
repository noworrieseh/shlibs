# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.map.ismap data.map.clear data.map.set

# shell.option.state MAP (see state).  bash: `shopt` and `set -o`, both of which print one
# `NAME<TAB>on|off` line per option.
__shell_option_state() {
    data.map.ismap "$1" || return 2
    shlibs.isvarname "$1" || return 2
    local __sos_m=$1 __sos_list __sos_n __sos_s __sos_r IFS=$' \t\n'
    __sos_list="$(shopt)
$(set -o)"
    data.map.clear "$__sos_m"
    while read -r __sos_n __sos_s __sos_r; do
        case $__sos_s in
            on|off) ;;
            *) continue ;;
        esac
        [ -z "$__sos_r" ] || continue
        [ -n "$__sos_n" ] || continue
        case $__sos_s in
            on) data.map.set "$__sos_m" "$__sos_n" on ;;
            *) data.map.set "$__sos_m" "$__sos_n" off ;;
        esac
    done <<__SOS_EOF__
$__sos_list
__SOS_EOF__
}
