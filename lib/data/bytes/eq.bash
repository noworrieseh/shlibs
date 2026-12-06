# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See eq.  bash (3.2 to 5.x): data.bytes.valid checks the names and both arrays, then
# data.bytes.eq_fast compares them.
shlibs.import data.bytes.valid data.bytes.eq_fast

__data_bytes_eq() {
    [[ $# -eq 2 ]] || return 2
    data.bytes.valid "$1" && data.bytes.valid "$2" || return 2
    data.bytes.eq_fast "$1" "$2"
}
