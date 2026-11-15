
__str_capitalize() {
    setopt localoptions noksharrays
    shlibs.retvar "$2" "${(U)1[1]}${1[2,-1]}"
}
