
__str_stripall() {
    shlibs.retvar "$3" "${1//${~2}}"
}
