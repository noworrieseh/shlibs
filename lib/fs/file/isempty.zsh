
# fs.file.isempty for zsh: see the default.  A zsh glob that matches nothing is an error unless it has
# the N qualifier; (DN[1]) stops at the first entry, dot names included.
__fs_file_isempty() {
    emulate -L zsh
    [[ -n "$1" ]] || return 2
    if [[ -d "$1" ]]; then
        local -a __fie_m
        __fie_m=( "${1%/}"/*(DN[1]) )
        (( ${#__fie_m} == 0 ))
        return
    fi
    [[ -e "$1" && ! -s "$1" ]]
}
