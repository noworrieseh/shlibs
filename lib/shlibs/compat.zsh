# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# zsh: arrays are 1-based and $arr is every element; unquoted scalars are not split.
# emulate -L also resets any options the caller changed, and everything is restored
# when CMD returns.
__shlibs_compat() {
    emulate -L zsh
    setopt ksh_arrays sh_word_split typeset_silent
    "$@"
}
