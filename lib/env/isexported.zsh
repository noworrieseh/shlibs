# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# env.isexported for zsh: see the default.  ${(t)NAME} lists the parameter's type and flags
# (scalar-export, array-export ...) with no process.
__env_isexported() {
    shlibs.isvarname "$1" || return 2
    [[ "${(Pt)1}" == *export* ]]
}
