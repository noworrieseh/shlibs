# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.map.ismap

# See native.  ksh93: OUT must be an associative array (${@OUT} shows typeset -A); it is emptied with
# unset and typeset -A, as in clear.ksh (OUT=() would make it a compound variable, and unset cannot
# remove some keys), then each key of MAP.
__data_map_native() {
    [ $# -eq 2 ] || return 2
    data.map.ismap "$1" || return 2
    shlibs.isvarname "$2" || return 2
    eval "__dmn_f=\${@$2}"
    case $__dmn_f in *-A\ *) ;; *) return 2 ;; esac
    [ "$1" != "$2" ] || return 0
    unset "$2"
    typeset -A "$2"
    eval "for __dmn_k in \"\${!$1[@]}\"; do $2[\$__dmn_k]=\${$1[\$__dmn_k]}; done"
    return 0
}
