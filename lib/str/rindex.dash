# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import str._utf8 shell.retvar

# str.rindex STRING SUB [OUTVAR]   see rindex.  The sh file: the position of the last SUB in characters
# of UTF-8 text (lib/str/_utf8), not in the bytes dash counts.
__str_rindex() {
    local __str_rindex_p __str_rindex_n
    [ $# -ge 2 ] || return 2
    case $1 in
        *"$2"*)
            __str_rindex_p=${1%"$2"*}
            __str_u8_len "$__str_rindex_p" __str_rindex_n
            shell.retvar "$3" "$__str_rindex_n"
            ;;
        *)
            shell.retvar "$3" '' || return 2
            return 1
            ;;
    esac
}
