# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# proc.wait for sh.  dash keeps the default: its `wait` loses no status when a trapped signal comes as the child ends
# (none in 400, Linux, 2026-12-13).  bash in POSIX mode (/bin/sh on macOS; SHLIBS_SHELL_INT is sh) is still bash, and
# loses it as bash does (36 in 400 on Linux), so it takes the bash variant (wait.bash), whose reading of `trap -p` covers
# POSIX mode's form.  One difference: in POSIX mode bash drops a job, and the status it kept, as soon as one `wait` has
# given it (the next says 127), so __proc_wait_kept asks once, as in ksh93 (wait.ksh): a trapped signal that comes during
# that one `wait`, which does not block, is not caught.
shlibs.import shell.isbash
shell.isbash || return 1
shlibs.base bash

__proc_wait_kept() {
    local __pwp_b
    wait "$1" 2>/dev/null; __pwp_b=$?
    shell.retvar "${2:-}" "$__pwp_b"
}
