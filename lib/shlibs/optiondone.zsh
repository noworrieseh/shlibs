# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

__shlibs_optiondone() {
    (( ${#__SHLIBS_OPT_STACK} > 0 )) || return 1

    eval "${__SHLIBS_OPT_STACK[-1]}"
    __SHLIBS_OPT_STACK[-1]=()
}


#optiondone() { __shlibs_optiondone "$@"; }
