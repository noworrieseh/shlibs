# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import shell.retvar

# zsh only treats the pattern as a glob if it is written ${~2}.
__str_lstrip() {
    shell.retvar "$3" "${1##${~2}}"
}
