# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# time.sleep for bash 4.1+ (see sleep): `read -t SECONDS` on a descriptor that never has data waits without a process, to
# the microsecond.  The descriptor is a FIFO opened for reading and writing (it never waits for the other side, and
# holding the write end means no end of file), made the first time in a shell and its name removed at once: one mkfifo and
# one rm per shell, then nothing.  Subshells inherit it.  `read -t` takes the decimal with a `.` whatever the locale.
#
# Once a subshell has closed it (io.fd.closefrom), other code can be given its number, and the read would take that
# code's data.  So it is moved to a high number (the first free one from 250 down), away from the lowest-free numbers
# `exec {var}` hands out, and each call checks `[ -p /dev/fd/N ]` (bash's test looks at descriptor N itself, no process).
# One that is gone or not a FIFO is replaced; where none can be made (no mkfifo, no writable TMPDIR) ext.proc.sleep
# waits, as in the portable default, and that shell does not try again (__time_sleep_fd is `-`).  Nothing is redirected
# on the common path: `2>/dev/null` would open /dev/null on every call.
# An older bash runs the portable default (fractional `read -t` is 4.0, `exec {var}<>` 4.1).
if shlibs.bashbefore 4 1; then return 1; fi
shlibs.import io.fd.open ext.fs.mkfifo ext.fs.remove ext.proc.sleep validate.udecimal

# the descriptor: empty before the first sleep, `-` where none can be opened
__time_sleep_fd=

# __time_sleep_open   open the descriptor that never has data, in __time_sleep_fd.  Status 1 (and `-`) when it cannot be.
__time_sleep_open() {
    local __tso_p=${TMPDIR:-/tmp}/shlibs-sleep.$BASHPID.$RANDOM __tso_f __tso_n=250
    __time_sleep_fd=-
    # only a FIFO this call made is opened: a name someone else took is not used
    ext.fs.mkfifo "$__tso_p" 2>/dev/null || return 1
    io.fd.open __tso_f rw "$__tso_p" 2>/dev/null
    set -- $?
    ext.fs.remove "$__tso_p" 2>/dev/null
    [ "$1" = 0 ] && [ -n "$__tso_f" ] || return 1
    # the first free number from 250 down (a redirection from it fails), then the FIFO moved there
    while [ "$__tso_n" -gt 100 ] && { true <&"$__tso_n"; } 2>/dev/null; do __tso_n=$((__tso_n - 1)); done
    if [ "$__tso_n" -gt 100 ] && { eval "exec $__tso_n<&$__tso_f"; } 2>/dev/null; then
        eval "exec $__tso_f<&-"
        __tso_f=$__tso_n
    fi
    __time_sleep_fd=$__tso_f
}

__time_sleep() {
    [ $# -eq 1 ] || return 2
    validate.udecimal "$1" || return 2
    # all zeros: nothing to wait for
    case $1 in *[123456789]*) ;; *) return 0 ;; esac
    if [ ! -p "/dev/fd/$__time_sleep_fd" ]; then
        [ "$__time_sleep_fd" != - ] && __time_sleep_open || { ext.proc.sleep "$1"; return; }
    fi
    local __tsl_v
    if read -r -t "$1" -u "$__time_sleep_fd" __tsl_v; then
        :
    elif [ $? -gt 128 ]; then
        # the time ran out (bash 5.3 runs a trap and reads on to 128+SIGALRM)
        return 0
    fi
    # data on it, or an error: not a FIFO to wait on.  A new one next time; this wait by ext.proc.sleep
    __time_sleep_fd=
    ext.proc.sleep "$1"
}
