# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

__str_upper() {
    shell.retvar "$2" "${(U)1}"
}
