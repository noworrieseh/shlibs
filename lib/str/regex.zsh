
# See regex.  zsh keeps the groups in $match, which noksharrays makes 1-based, so this
# works whether or not the caller runs under shlibs.compat.
__str_regex() {
    setopt localoptions noksharrays
    [[ $1 =~ $2 ]] || return 1
    __shlibs_retvar "$3" "${match[1]-}"
}
