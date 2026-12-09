# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.map.ismap

# See delete.  ksh93: unset "NAME[$KEY]" (KEY expanded when the eval runs, never in its text).  ksh93u+
# cannot unset a key that holds [, ] or \ (unset reports success and the key stays, whatever the
# quoting), so for those the map is built again without it: every other key copied to a working map
# (a global, __dmd_t), NAME emptied, the keys copied back.
__data_map_delete() {
    data.map.ismap "$1" || return 2
    [[ -v ${1}__ro ]] && return 1   # data.map.readonly
    case $2 in
        *\[*|*\]*|*\\*) ;;
        *) eval "unset \"$1[\$2]\""; return 0 ;;
    esac
    eval "[[ -n \${$1[\$2]+x} ]]" || return 0
    unset __dmd_t
    typeset -A __dmd_t
    eval "for __dmd_k in \"\${!$1[@]}\"; do [[ \$__dmd_k == \"\$2\" ]] || __dmd_t[\$__dmd_k]=\${$1[\$__dmd_k]}; done"
    unset "$1"
    typeset -A "$1"
    eval "for __dmd_k in \"\${!__dmd_t[@]}\"; do $1[\$__dmd_k]=\${__dmd_t[\$__dmd_k]}; done"
    unset __dmd_t
    return 0
}
