# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# data.map.copy SRC DST (see copy).  zsh: all keys and values at once.
shlibs.import data.map.global
shlibs.import data.map.ismap
__data_map_copy() {
    data.map.ismap "$1" || return 2
    shlibs.isvarname "$2" || return 2
    data.map.global "$2" || return
    eval "$2=(\"\${(@kv)$1}\")"
}
