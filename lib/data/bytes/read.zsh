# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# See read.  zsh: the whole file in one read (zsh/mapfile, or one cat if the module is missing),
# then data.bytes.fromstr's one printf for its bytes.
shlibs.import data.bytes.fromstr
shlibs.import ext.fs.cat
zmodload -F zsh/mapfile p:mapfile 2>/dev/null

__data_bytes_read() {
    data.array.isarray "$2" || return 2
    [[ $# -eq 2 ]] || return 2
    shlibs.isvarname "$2" || return 2
    [[ -r $1 && ! -d $1 ]] || return 1
    setopt localoptions noksharrays
    local LC_ALL=C __dbr_d
    if (( ${+mapfile} )); then
        __dbr_d=${mapfile[$1]}
    else
        __dbr_d=$(ext.fs.cat "$1"; print -n x) || return 1
        __dbr_d=${__dbr_d%x}
    fi
    data.bytes.fromstr "$__dbr_d" "$2"
}
