# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# proc.wait for ksh93: the bash variant (wait.bash), for the same reason.  ksh93 loses a child's exit status in `wait` as
# bash does when a trapped signal comes as the child ends (the `wait` gives 1, the next 127): measured in about 1 of 25
# runs on Linux (2026-12-13).  Outside `wait` it collects the child and keeps the status, and `jobs -p` and `trap -p` (a
# trap's body on one line, $'...') read as in bash.  One difference: ksh93 gives a kept status to one `wait` only, and
# 127 to the next, so __proc_wait_kept asks once (a trapped signal that comes during that one `wait`, which does not
# block, is not caught) and maps ksh93's 256+N for signal N to 128+N, as the default does.
shlibs.base bash

__proc_wait_kept() {
    local __pwp_b
    wait "$1" 2>/dev/null; __pwp_b=$?
    [ "$__pwp_b" -le 256 ] || __pwp_b=$((__pwp_b - 128))
    shell.retvar "${2:-}" "$__pwp_b"
}
