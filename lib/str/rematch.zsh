shlibs.import data.array.isarray

# See rematch.  zsh: $MATCH is the match and $match the groups.  An invalid regex makes [[ =~ ]]
# return 1, as no match does; the check str.regex uses (regex.zsh) tells them apart.
shlibs.import str.regex data.array.clear data.array.push

__str_rematch() {
    data.array.isarray "$3" || return 2   # a data.array made by data.array.global or data.array.local
    local __str_rematch_x
    setopt localoptions noksharrays
    [[ $# -eq 3 ]] || return 2
    shlibs.isvarname "$3" || return 2
    if ! { [[ $1 =~ $2 ]]; } 2>/dev/null; then
        str.regex "$1" "$2" __str_rematch_x
        return
    fi
    data.array.clear "$3"
    data.array.push "$3" "$MATCH"
    # $match is unset, not empty, when REGEX has no groups, and "${match[@]}" would then give one
    # empty word
    (( ${#match} )) && data.array.push "$3" "${match[@]}"
}
