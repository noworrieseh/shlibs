# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See global.  ksh93: `typeset -a NAME` in a POSIX function makes a global (they have no scope of their
# own).  A name is taken when `typeset +p` shows anything for it, which covers a variable declared without
# a value.  Never NAME=(): in ksh93 that is an empty compound variable, not an empty array.
__data_array_global() {
    [ $# -ge 1 ] || return 2
    shlibs.isvarname "$1" || return 2
    [[ -z $(typeset +p "$1") ]] || return 1
    __dagl_n=$1
    shift
    typeset -a "$__dagl_n"
    (( $# == 0 )) || eval "$__dagl_n=(\"\$@\")"
}
