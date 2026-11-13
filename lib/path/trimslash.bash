
__path_trimslash() {
    local __p="$1"
    optionuse extglob
    __p="${__p%%+(/)}"
    optiondone
    [[ -z "$__p" && "$1" == /* ]] && __p="/"
    __shlibs_retvar "$2" "$__p"
}

