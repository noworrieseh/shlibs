
# str.squote STRING [OUTVAR] (see squote).  bash (3.2 on; squote.zsh sources this file): one
# ${1//\'/...} instead of the default's loop, which scans the rest of the string again at every quote
# (a 34 KB file took 270 ms that way).  The replacement is a variable, so that no bash version reads
# its backslash or a `&` in it (bash 5.2's patsub_replacement) as anything but itself.
__str_squote() {
    local __str_squote_r="'\\''" __str_squote_s
    __str_squote_s=${1//\'/$__str_squote_r}
    shlibs.retvar "$2" "'$__str_squote_s'"
}
