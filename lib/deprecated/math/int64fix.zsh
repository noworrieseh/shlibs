# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See int64fix.  zsh: one substitution over every element, matching whole elements only, assigned
# back with ${(PA)NAME::=...} (set -A would take a leading "-" for an option).

__math_int64fix() {
    [[ $# -eq 1 ]] || return 2
    shlibs.isvarname "$1" || return 2
    setopt localoptions noksharrays
    local -a __mf_a
    __mf_a=("${(@P)1}")
    __mf_a=("${(@)__mf_a/#%-9223372036854775808/(-9223372036854775807-1)}")
    : ${(PA)1::="${(@)__mf_a}"}
}
