
__str_stripall() {
    printf '%s\n' "${1//${~2}}"
}
