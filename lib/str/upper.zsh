# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import shell.retvar

__str_upper() {
    shell.retvar "$2" "${(U)1}"
}
