# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# Deprecated: use log.debug directly.
#
# shlibs.log MESSAGE...   for ksh93 (see log): the alias reads the caller's name where shlibs.log is
# written, and the wrapper hands it to __log_debug (lib/log/_common.ksh) in place of its own, which
# the log.debug alias would name.  Single quotes: ${.sh.fun-} is read in the caller.

shlibs.base
SHLIBS_ALIAS='__shlibs_log_who=${.sh.fun-} __shlibs_log'

__shlibs_log() {
    __log_who=${__shlibs_log_who-} __log_debug "$@"
}
