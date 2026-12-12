# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import shell.retvar

# See lower.  ksh93: a local with the lower-case attribute (typeset -l) converts as it is assigned, in the
# locale's letters (É to é in UTF-8); no process.
__str_lower() {
    local -l __str_lower_v=$1
    shell.retvar "$2" "$__str_lower_v"
}
