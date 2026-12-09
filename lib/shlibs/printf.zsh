# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See printf.  zsh: printf -v, in the C locale, with octalzeroes so that a number such as 010 is
# octal as in POSIX (zsh reads it as decimal otherwise), and without multibyte: LC_ALL=C alone leaves
# zsh's printf counting characters on glibc (a precision of 1 on é gives all of é, not its first byte).
__shlibs_printf() {
    setopt localoptions octalzeroes nomultibyte
    [[ $# -ge 2 ]] || return 2
    local LC_ALL=C
    if [[ -z $1 ]]; then
        printf -- "${@:2}"
        return
    fi
    shlibs.isvarname "$1" || return 2
    printf -v "$1" -- "${@:2}"
}
