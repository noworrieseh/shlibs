# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import data.array.local str.isdigit

# See ready.  zsh: zselect, from the zsh/zselect module; its result array is a data.array array that
# zselect writes into as a builtin target.
zmodload zsh/zselect 2>/dev/null

__io_fd_ready() {
    str.isdigit "$1" || return 2
    data.array.local __io_fd_sel
    zselect -a __io_fd_sel -t 0 -r "$1" 2>/dev/null
}
