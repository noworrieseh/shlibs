shlibs.import data.array.isarray

# See rematch.  bash: BASH_REMATCH holds the match and every group (empty for one that did not
# take part); it is copied first, because the data.array.* calls could run another match.
shlibs.import data.array.clear data.array.push data.array.local
__str_rematch() {
    data.array.isarray "$3" || return 2   # a data.array made by data.array.global or data.array.local
    [[ $# -eq 3 ]] || return 2
    shlibs.isvarname "$3" || return 2
    [[ $1 =~ $2 ]]
    case $? in
        0) ;;
        1) return 1 ;;
        *) return 2 ;;
    esac
    data.array.local __str_rematch_m=("${BASH_REMATCH[@]}")
    data.array.clear "$3"
    data.array.push "$3" "${__str_rematch_m[@]}"
}
