
# array.unshift NAME VALUE...   insert the elements at the front, in the order given
__array_unshift() {
    shlibs.isvarname "$1" || return 2
    local __array_unshift_n=$1
    shift
    [ $# -gt 0 ] || return 0
    # ${${name}[@]}, not ${$name[@]}: in zsh the latter reads $name[@] as a subscript
    eval "$__array_unshift_n=(\"\$@\" \"\${${__array_unshift_n}[@]}\")"
}
