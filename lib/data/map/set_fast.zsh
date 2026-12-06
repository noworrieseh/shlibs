# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# data.map.set_fast NAME KEY VALUE [KEY VALUE ...] (see set_fast).  zsh: name[$1]=$2 inside eval, the
# key and value expanded once and used as they are (typeset -g "${name}[$key]=$value" would evaluate
# the key a second time), no checks.
__data_map_set_fast() {
    local __dmsf_m=$1
    shift
    while (( $# >= 2 )); do
        eval "${__dmsf_m}[\$1]=\$2"
        shift 2
    done
}
