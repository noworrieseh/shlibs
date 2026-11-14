shlibs.import array.clear
shlibs.import array.push

# file.glob for zsh: see the default.  ${~1} makes the value a pattern, (N) is nullglob for this one
# expansion; emulate -L zsh sets zsh's own glob rules (no dotglob) inside the function only.
__file_glob() {
    emulate -L zsh
    [[ -n "$1" ]] || return 2
    shlibs.isvarname "$2" || return 2
    local -a __fgl_m
    __fgl_m=( ${~1}(N) )
    __array_clear "$2"
    (( ${#__fgl_m} )) || return 1
    __array_push "$2" "${__fgl_m[@]}"
}
