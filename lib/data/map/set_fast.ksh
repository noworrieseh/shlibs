# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# See set_fast.  ksh93: NAME[KEY]=VALUE for each pair, nothing checked.  ksh93 would store the empty key
# (bash refuses it); it is skipped, as the default does, so no shell has one.
__data_map_set_fast() {
    __dmsf_n=$1
    shift
    while (( $# >= 2 )); do
        [[ -z $1 ]] || eval "$__dmsf_n[\$1]=\$2"
        shift 2
    done
}
