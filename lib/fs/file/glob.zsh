# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray
shlibs.import data.array.clear data.array.local
shlibs.import data.array.append

# fs.file.glob for zsh: see the default.  ${~1} makes the value a pattern, (N) is nullglob for this one
# expansion; emulate -L zsh sets zsh's own glob rules (no dotglob) inside the function only.
__fs_file_glob() {
    data.array.isarray "$2" || return 2
    emulate -L zsh
    [[ -n "$1" ]] || return 2
    shlibs.isvarname "$2" || return 2
    data.array.local __fgl_m
    __fgl_m=( ${~1}(N) )
    data.array.clear "$2"
    (( ${#__fgl_m} )) || return 1
    data.array.append "$2" "${__fgl_m[@]}"
}
