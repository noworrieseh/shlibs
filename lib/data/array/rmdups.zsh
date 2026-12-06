# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# See rmdups.  (u) drops repeats, keeping the first.
__data_array_rmdups() {
    [ $# -eq 1 ] || return 2
    emulate -L zsh
    data.array.isarray "$1" || return 2
    eval "$1=(\"\${(@u)$1}\")"
}
