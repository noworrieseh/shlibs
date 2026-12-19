# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# lib/log/warn.ksh: log.warn for ksh93, which names its caller (see _common.ksh).  The function is the
# default's; the alias adds the caller's name.  Single quotes: ${.sh.fun-} is read where log.warn is written.
shlibs.base
SHLIBS_ALIAS='__log_who=${.sh.fun-} __log_warn'
