
# See words.  ${=1} splits on $IFS and drops empty fields, so IFS is set to white space here
# (the caller's value comes back on return).  The array is built with an assignment, not set -A,
# because set -A swallows a first word such as --foo.
__str_words() {
    shlibs.isvarname "$2" || return 2
    local IFS=$' \t\n'
    eval "$2=(\${=1})"
}
