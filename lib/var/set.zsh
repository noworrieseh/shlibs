# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# var.set NAME VALUE   see set. zsh: ${(Pt)NAME} names NAME's type and flags ("scalar-readonly"), so a
# read-only NAME returns 1 before the assignment. The assignment is eval "NAME=\$2", not
# typeset -g "NAME=VALUE": both reach a caller's local, but a typeset error is fatal in zsh, and
# typeset -g on a NAME that is already an array or a map fails with "inconsistent type for assignment"
# and aborts the whole script. eval replaces such a NAME with a plain string instead.
__var_set() {
    [ $# -eq 2 ] || return 2
    shlibs.isvarname "$1" || return 2
    [[ ${(Pt)1} == *readonly* ]] && return 1
    eval "$1=\$2"
}
