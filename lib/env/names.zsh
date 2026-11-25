shlibs.import data.array.isarray
shlibs.import data.array.clear data.array.local
shlibs.import data.array.push

# env.names for zsh: see the default.  $parameters (zsh/parameter) maps each name to its type; the
# exported ones contain "export".  (o) sorts the names.
zmodload zsh/parameter 2>/dev/null
__env_names() {
    data.array.isarray "$1" || return 2   # a data.array made by data.array.global or data.array.local
    emulate -L zsh
    shlibs.isvarname "$1" || return 2
    data.array.local __enm_n
    __enm_n=( ${(ko)parameters[(R)*export*]} )
    data.array.clear "$1"
    (( ${#__enm_n} )) || return 0
    data.array.push "$1" "${__enm_n[@]}"
}
