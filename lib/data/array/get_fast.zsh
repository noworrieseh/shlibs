# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# data.array.get_fast NAME INDEX [OUTVAR] (see get_fast).  zsh: arrays count from 1 unless ksh_arrays
# is set (shlibs.compat sets it), so the subscript is INDEX + 1 or INDEX; [[ -o ]] costs less than
# emulate -L.
__data_array_get_fast() {
    local __dagf_v
    if [[ -o ksharrays ]]; then
        __dagf_v=${${(P)1}[$2]}
    else
        __dagf_v=${${(P)1}[$2 + 1]}
    fi
    if [[ -n $3 ]]; then
        typeset -g "${3}=${__dagf_v}"
    else
        print -r -- "$__dagf_v"
    fi
}
