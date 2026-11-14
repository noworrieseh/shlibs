
__str_capitalize() {
    setopt localoptions noksharrays
    __shlibs_retvar "$2" "${(U)1[1]}${1[2,-1]}"
}
