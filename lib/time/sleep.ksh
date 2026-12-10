# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import validate.udecimal

# time.sleep for ksh93 (see sleep): the builtin sleep, which takes a fraction and starts no process.  It reads the number
# in the locale's decimal format (`0.1` is "bad number" under de_DE, status 1 at once), so it runs with LC_ALL=C, which
# a builtin's prefix assignment sets for that command only.  A trapped signal can end it early.
__time_sleep() {
    [ $# -eq 1 ] || return 2
    validate.udecimal "$1" || return 2
    # all zeros: nothing to wait for
    case $1 in *[123456789]*) ;; *) return 0 ;; esac
    LC_ALL=C sleep "$1" && return 0
    # 256+N: a trapped signal N ended it, which is not a failure (0); otherwise sleep failed (1)
    [ $? -gt 128 ]
}
