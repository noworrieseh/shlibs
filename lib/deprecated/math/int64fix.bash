# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See int64fix.  bash (3.2 to 5.x): one substitution over every element.  bash itself reads
# -9223372036854775808 back, but the array may go to code that also runs elsewhere.

__math_int64fix() {
    [[ $# -eq 1 ]] || return 2
    shlibs.isvarname "$1" || return 2
    eval "$1=(\"\${$1[@]/#-9223372036854775808/(-9223372036854775807-1)}\")"
}
