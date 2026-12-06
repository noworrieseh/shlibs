# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# data.array.isarray NAME   status 0 if NAME is an indexed array (empty included, global or local); 1 if
# not (unset, a scalar, an association or map); 2 for a bad name.  zsh: the (t) type flag, no
# process ("array", "array-local", "array-export" ...).
__data_array_isarray() {
    (( $# == 1 )) || return 2
    shlibs.isvarname "$1" || return 2
    [[ ${(tP)1} == array* ]]
}
