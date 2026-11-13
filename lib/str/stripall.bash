
# bash: pattern substitution is built in.
__str_stripall() {
    printf '%s\n' "${1//$2}"
}
