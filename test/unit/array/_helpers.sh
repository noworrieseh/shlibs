# (not a test) helpers shared by the array tests; they use only array.*, like portable code would.

# contents NAME: the elements, each followed by |   (so "a|b|" for two elements)
contents() {
    local __n __i __v __out=
    array.length "$1" __n
    __i=0
    while [ "$__i" -lt "$__n" ]; do
        array.get "$1" "$__i" __v
        __out="$__out$__v|"
        __i=$((__i + 1))
    done
    printf '%s' "$__out"
}
