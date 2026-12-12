# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import shell.retvar

__str_capitalize() {
    setopt localoptions noksharrays
    shell.retvar "$2" "${(U)1[1]}${1[2,-1]}"
}
