# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import str._utf8

# str.isspace STRING   see isspace.  The sh file: Unicode white space counts too (see trim.sh).
__str_isspace() {
    [ $# -eq 1 ] || return 2
    case $1 in
        '') return 1 ;;
        *$__str_u8_H*) ;;
        *[![:space:]]*) return 1 ;;
        *) return 0 ;;
    esac
    local __str_isspace_s
    __str_u8_lws "$1" __str_isspace_s
    [ -z "$__str_isspace_s" ]
}
