# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

__str_stripall() {
    shell.retvar "$3" "${1//${~2}}"
}
