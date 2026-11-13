# Native associative-array scenarios.  Sourced by perf-main.sh only when the
# shell has them (bash 4.2+ and zsh), so bash 3, ksh and dash never parse the
# syntax below.  Subscripts are unquoted ($k) because that is the one spelling
# that behaves the same in bash and zsh.

typeset -gA A

native_setup() {
    i=0
    while [ "$i" -lt "$K" ]; do
        A[k$i]=val
        i=$((i+1))
    done
}

native_check() {
    [ "${A[k0]}" = val ] && [ "${#A[@]}" -eq "$K" ]
}

if [ "$SHLIBS_SHELL" = zsh ]; then
    NATIVE_KEYS_BODY='ks=("${(@k)A}")'
else
    NATIVE_KEYS_BODY='ks=("${!A[@]}")'
fi
