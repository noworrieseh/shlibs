
# See words.  ${=1} splits on whitespace and drops empty fields.  The array is built
# with an assignment, not set -A, because set -A swallows a first word such as --foo.
__str_words() {
    case $2 in ''|[0-9]*|*[!A-Za-z0-9_]*) return 2 ;; esac
    eval "$2=(\${=1})"
}
