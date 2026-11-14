
# See printf.  bash: printf -v, in the C locale (the caller's LC_ALL comes back on return).  The --
# keeps a FORMAT that starts with - from being read as an option.
__shlibs_printf() {
    [[ $# -ge 2 ]] || return 2
    local LC_ALL=C
    if [[ -z $1 ]]; then
        printf -- "${@:2}"
        return
    fi
    shlibs.isvarname "$1" || return 2
    printf -v "$1" -- "${@:2}"
}
