
# file.lines for bash 4+: see the default.  mapfile -t reads every line in one builtin (a last line
# with no newline included) into the native array that array.* uses in bash.
__file_lines() {
    [[ -n "$1" ]] || return 1
    shlibs.isvarname "$2" || return 2
    if [[ "$1" == - ]]; then
        mapfile -t "$2"
    else
        [[ -d "$1" || ! -r "$1" ]] && return 1
        mapfile -t "$2" < "$1"
    fi
}
