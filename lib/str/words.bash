# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# str.words STRING ARRAYVAR
#
# Split STRING on whitespace (spaces, tabs and newlines) into the array ARRAYVAR.
# Returns 2 for a bad ARRAYVAR name.
__str_words() {
    data.array.isarray "$2" || return 2
    shlibs.isvarname "$2" || return 2
    IFS=$' \t\n' read -r -d '' -a "$2" <<< "$1" || :
}
