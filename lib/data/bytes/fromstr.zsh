# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# See fromstr.  zsh: the string is split into its characters, and one printf turns them all into
# byte values ("'c" is the code of c; "'" and a NUL give 0), in the C locale.

__data_bytes_fromstr() {
    data.array.isarray "$2" || return 2
    [[ $# -eq 2 ]] || return 2
    shlibs.isvarname "$2" || return 2
    setopt localoptions noksharrays
    local LC_ALL=C IFS=$' \t\n' __dbfs_s
    local -a __dbfs_c
    if [[ -n $1 ]]; then
        __dbfs_c=("${(@s::)1}")
        printf -v __dbfs_s '%d ' "'"${^__dbfs_c}
        set -A "$2" ${=__dbfs_s}
    else
        set -A "$2"
    fi
}
