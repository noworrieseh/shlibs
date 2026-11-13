
__str_strip() {
    printf '%s\n' "${1/${~2}}"
}
