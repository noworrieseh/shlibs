# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import shell.retvar

# See now.  ksh93's printf formats the current time with no process, %N being its nanoseconds (to the
# microsecond on macOS): $(printf '%(%s %N)T' now) runs the builtin in the same process.  The seconds
# and the first six digits of the nanoseconds make the microseconds, as text (no arithmetic: ksh93's is
# a double on arm64, exact only to 2^53, which this number is still below, but text needs no care).
__time_now() {
    [ -z "$1" ] || shlibs.isvarname "$1" || return 2
    local __tn_t __tn_n
    __tn_t=$(printf '%(%s %N)T' now)
    __tn_n=${__tn_t#* }
    while [ "${#__tn_n}" -lt 9 ]; do __tn_n=0$__tn_n; done
    shell.retvar "$1" "${__tn_t% *}${__tn_n%???}"
}
