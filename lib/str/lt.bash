# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See lt.  [[ < ]] compares in the locale's order in bash 4.1+, so LC_ALL is C for the call (the
# caller's value comes back on return).  zsh compares by character code, which C makes bytes.
__str_lt() {
    [[ $# -eq 2 ]] || return 2
    local LC_ALL=C
    [[ $1 < $2 ]]
}
