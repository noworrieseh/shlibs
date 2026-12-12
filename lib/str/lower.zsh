# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import shell.retvar

__str_lower() {
    shell.retvar "$2" "${(L)1}"
}
