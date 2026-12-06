# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See match.  zsh treats a variable as a glob pattern only when it is written ${~2}.
__str_match() {
    [[ $# -eq 2 ]] || return 2
    case $1 in
        ${~2}) return 0 ;;
    esac
    return 1
}
