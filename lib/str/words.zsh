# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.isarray

# See words.  ${=1} splits on $IFS and drops empty fields, so IFS is set to white space here
# (the caller's value comes back on return).  The split words are put into the caller's array with
# data.array.*; a plain assignment would swallow a first word such as --foo.
shlibs.import data.array.local data.array.fill

__str_words() {
    data.array.isarray "$2" || return 2
    shlibs.isvarname "$2" || return 2
    local IFS=$' \t\n'
    data.array.local _sw_w=(${=1})
    data.array.fill "$2" "${_sw_w[@]}"
}
