
# bash: pattern substitution is built in.
__str_strip() {
    printf '%s\n' "${1/$2}"
}
