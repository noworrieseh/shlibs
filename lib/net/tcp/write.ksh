# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import fs.file.copyout str.isdigit

# See write.  The default's `trap '' PIPE` does not work in ksh93u+: its printf and print then report no
# error for a write to a closed peer (status 0), and in a subshell that ksh did not fork (a "virtual" one)
# the failed write crashed ksh itself (status 256+5).  So the subshell is forked (`ulimit -t unlimited`,
# as in io/fd/closefrom.ksh) and keeps the default SIGPIPE: a closed peer kills it, never the script.
# Its status is then 256+13 (seen at a script's top level) or 13 (seen inside the test harness; why it
# differs there was not found): any failure is the failed write, 1.
__net_tcp_write() {
    str.isdigit "$1" || return 2
    (
        ulimit -t unlimited 2>/dev/null
        printf '%s' "$2" && { [ -z "${3-}" ] || fs.file.copyout "$3"; }
    ) >&"$1" 2>/dev/null || return 1
}
