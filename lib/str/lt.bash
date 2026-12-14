# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See lt.  [[ < ]] compares in the locale's order in bash 4.1+, so LC_ALL is C for the call (the
# caller's value comes back on return).  zsh compares by character code, which C makes bytes.
__str_lt() {
    [[ $# -eq 2 ]] || return 2
    local __str_lt_lc=${LC_ALL-} __str_lt_rc=0   # for bash 3.2.0: assigned back before returning
    local LC_ALL=C
    [[ $1 < $2 ]] || __str_lt_rc=1
    LC_ALL=$__str_lt_lc
    return $__str_lt_rc
}
