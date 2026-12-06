# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import str.isdigit

# See ready.  bash 4.1+: read -t 0.
if shlibs.bashbefore 4 1; then return 1; fi

__io_fd_ready() {
    str.isdigit "$1" || return 2
    read -t 0 -u "$1" 2>/dev/null
}
