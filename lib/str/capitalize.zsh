# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

__str_capitalize() {
    setopt localoptions noksharrays
    shlibs.retvar "$2" "${(U)1[1]}${1[2,-1]}"
}
