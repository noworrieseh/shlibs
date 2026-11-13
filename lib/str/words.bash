
# str.words STRING ARRAYVAR
#
# Split STRING on whitespace (spaces, tabs and newlines) into the array ARRAYVAR.
# Returns 2 for a bad ARRAYVAR name.
__str_words() {
    case $2 in ''|[0-9]*|*[!A-Za-z0-9_]*) return 2 ;; esac
    IFS=$' \t\n' read -r -d '' -a "$2" <<< "$1" || :
}
