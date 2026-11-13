
# See words.  ${=1} splits on whitespace and drops empty fields.  The array is built
# with an assignment, not set -A, because set -A swallows a first word such as --foo.
__str_words() {
    shlibs.isvarname "$2" || return 2
    eval "$2=(\${=1})"
}
