# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.map.ismap

# See readonly.  ksh93: NAME__ro=1 marks it for the writes (they return 1 rather than fail on a
# read-only variable), and typeset -r makes both read-only.
__data_map_readonly() {
    data.map.ismap "$1" || return 2
    [[ -v ${1}__ro ]] && return 0   # already read-only
    eval "${1}__ro=1"
    typeset -r "$1" "${1}__ro"
}
