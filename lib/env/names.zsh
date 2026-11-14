shlibs.import array.clear
shlibs.import array.push

# env.names for zsh: see the default.  $parameters (zsh/parameter) maps each name to its type; the
# exported ones contain "export".  (o) sorts the names.
zmodload zsh/parameter 2>/dev/null
__env_names() {
    emulate -L zsh
    shlibs.isvarname "$1" || return 2
    local -a __enm_n
    __enm_n=( ${(ko)parameters[(R)*export*]} )
    __array_clear "$1"
    (( ${#__enm_n} )) || return 0
    __array_push "$1" "${__enm_n[@]}"
}
