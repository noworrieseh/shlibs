# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import shell.retvar

# See upper.  ksh93: a local with the upper-case attribute (typeset -u) converts as it is assigned, in the
# locale's letters (é to É in UTF-8); no process.
__str_upper() {
    local -u __str_upper_v=$1
    shell.retvar "$2" "$__str_upper_v"
}
