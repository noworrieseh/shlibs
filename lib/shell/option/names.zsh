# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray data.array.clear data.array.append

# shell.option.names ARRAY (see names).  zsh: the keys of the parameter table's options array, the
# setopt names, sorted; no process.
zmodload zsh/parameter 2>/dev/null
__shell_option_names() {
    data.array.isarray "$1" || return 2
    emulate -L zsh
    shlibs.isvarname "$1" || return 2
    data.array.clear "$1"
    (( ${#options} )) || return 0
    data.array.append "$1" "${(ok)options[@]}"
}
