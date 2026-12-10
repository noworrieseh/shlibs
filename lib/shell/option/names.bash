# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray data.array.clear data.array.append

# shell.option.names ARRAY (see names).  bash: the set -o names and the shopt names, which compgen
# lists directly, so there is nothing to parse.
__shell_option_names() {
    data.array.isarray "$1" || return 2
    shlibs.isvarname "$1" || return 2
    local __son_a=$1 IFS=$' \t\n'
    data.array.clear "$__son_a"
    set -- $(compgen -A setopt) $(compgen -A shopt)
    set -- "$__son_a" "$@"
    unset __son_a
    [ $# -gt 1 ] || return 0
    data.array.append "$@"
}
