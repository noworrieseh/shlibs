# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import shell.retvar
shlibs.base

# See hostname.  ksh93 has no HOSTNAME variable, which bash and zsh read (set once, when the shell starts): the
# portable `uname -n` is asked on the first call, and its answer kept in __sys_hostname_ksh for the rest of the
# script, the same lifetime.
__sys_hostname() {
    [ -z "$1" ] || shlibs.isvarname "$1" || return 2
    if [ -z "${__sys_hostname_ksh-}" ]; then
        __sys_hostname_uname __sys_hostname_ksh || return 1
    fi
    shell.retvar "$1" "$__sys_hostname_ksh"
}
