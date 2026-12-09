# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# str.append NAME STRING (see append).  bash (3.2 on; append.zsh sources this file): NAME+=STRING in
# place of the default's NAME=${NAME-}STRING, which expands the whole current value (a copy of it)
# before it adds anything: appending 10 bytes 20000 times took 3.2 s that way, 0.2 s with +=
# (bash 5.3; zsh the same).  A variable with the integer attribute (declare -i) is not supported: +=
# adds numbers to it where the default evaluates the joined text, and the shells differ on both.
__str_append() {
    [ $# -eq 2 ] || return 2
    shlibs.isvarname "$1" || return 2
    eval "$1+=\$2"
}
