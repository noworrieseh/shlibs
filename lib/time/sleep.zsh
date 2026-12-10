# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# time.sleep for zsh (see sleep): `read -t SECONDS` on a descriptor that never has data waits without a process, to the
# microsecond (zselect, tried first, counts hundredths and waited 10 ms for 0.001).  As in sleep.bash, the descriptor is a
# FIFO opened for reading and writing, made the first time in a shell (one mkfifo, one rm; the name is removed at once)
# and inherited by subshells.  A trapped signal can end the read early.
#
# zsh cannot move a descriptor to a number above 9 of its choosing, so the FIFO keeps the number `exec {var}` gave it,
# which other code can be given once a subshell has closed it (io.fd.closefrom).  Each read is checked first:
# `[[ -p /dev/fd/N ]]` (open, a FIFO) and its inode (zstat, zsh/stat), so another file on that number is never read.
# One that is gone or not the FIFO is replaced; where none can be made ext.proc.sleep waits (and that shell does not
# try again).  Nothing is redirected on the common path: `2>/dev/null` would open /dev/null on every call.
#
# A zsh without zsh/stat (or zsh/datetime, whose EPOCHREALTIME names the FIFO) runs the portable default.
zmodload -F zsh/datetime p:EPOCHREALTIME 2>/dev/null || return 1
zmodload -F zsh/stat b:zstat 2>/dev/null || return 1
shlibs.import io.fd.open ext.fs.mkfifo ext.fs.remove ext.proc.sleep validate.udecimal

# the descriptor (empty before the first sleep, `-` where none can be opened) and its FIFO's inode
__time_sleep_fd= __time_sleep_ino=

# __time_sleep_open   open the descriptor that never has data, in __time_sleep_fd.  Status 1 (and `-`) when it cannot be.
__time_sleep_open() {
    local __tso_p=${TMPDIR:-/tmp}/shlibs-sleep.$$.${EPOCHREALTIME//[^0-9]/} __tso_f __tso_i
    __time_sleep_fd=-
    # only a FIFO this call made is opened: a name someone else took is not used
    ext.fs.mkfifo "$__tso_p" 2>/dev/null || return 1
    io.fd.open __tso_f rw "$__tso_p" 2>/dev/null
    set -- $?
    ext.fs.remove "$__tso_p" 2>/dev/null
    [[ $1 = 0 && -n $__tso_f ]] || return 1
    if ! zstat -A __tso_i +inode -f "$__tso_f" 2>/dev/null; then
        exec {__tso_f}<&-
        return 1
    fi
    __time_sleep_ino=$__tso_i
    __time_sleep_fd=$__tso_f
}

__time_sleep() {
    [ $# -eq 1 ] || return 2
    validate.udecimal "$1" || return 2
    # all zeros: nothing to wait for
    case $1 in *[123456789]*) ;; *) return 0 ;; esac
    local __tsl_x __tsl_v
    # the descriptor: open, a FIFO, and the FIFO this shell made
    if [[ ! -p /dev/fd/$__time_sleep_fd ]] || ! zstat -A __tsl_x +inode -f "$__time_sleep_fd" ||
            [[ $__tsl_x != "$__time_sleep_ino" ]]; then
        [[ $__time_sleep_fd != - ]] && __time_sleep_open || { ext.proc.sleep "$1"; return; }
    fi
    # status 1: the time ran out (or a trapped signal ended it)
    read -r -t "$1" -u "$__time_sleep_fd" __tsl_v || return 0
    # data on it: not a FIFO to wait on.  A new one next time; this wait by ext.proc.sleep
    __time_sleep_ino=
    ext.proc.sleep "$1"
}
