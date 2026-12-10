# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.map.ismap data.map.clear data.map.set

# shell.option.state MAP (see state).  zsh: the parameter table's options array maps each setopt
# name to on or off; no process.  An `emulate -L zsh` here would reset the options to zsh's defaults
# while the function runs, so it would report those, not the caller's: the reads below need no
# emulation (associative keys are spelled out, never indexed by a number).
zmodload zsh/parameter 2>/dev/null
__shell_option_state() {
    data.map.ismap "$1" || return 2
    shlibs.isvarname "$1" || return 2
    local __sos_n __sos_v
    data.map.clear "$1"
    for __sos_n in "${(k)options[@]}"; do
        __sos_v=${options[$__sos_n]}
        if [[ $__sos_v == on ]]; then
            data.map.set "$1" "$__sos_n" on
        else
            data.map.set "$1" "$__sos_n" off
        fi
    done
}
