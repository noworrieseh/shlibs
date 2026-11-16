
# See rematch.  zsh: $MATCH is the match and $match the groups.  An invalid regex makes [[ =~ ]]
# return 1, as no match does; the check str.regex uses (regex.zsh) tells them apart.
shlibs.import str.regex data.array.clear data.array.push

__str_rematch() {
    local __str_rematch_x
    setopt localoptions noksharrays
    [[ $# -eq 3 ]] || return 2
    shlibs.isvarname "$3" || return 2
    if ! { [[ $1 =~ $2 ]]; } 2>/dev/null; then
        str.regex "$1" "$2" __str_rematch_x
        return
    fi
    local -a __str_rematch_m
    # $match is unset, not empty, when REGEX has no groups, and "${match[@]}" would then give one
    # empty word
    __str_rematch_m=("$MATCH")
    (( ${#match} )) && __str_rematch_m+=("${match[@]}")
    data.array.clear "$3"
    data.array.push "$3" "${__str_rematch_m[@]}"
}
