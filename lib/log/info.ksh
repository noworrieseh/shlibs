# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# lib/log/info.ksh: log.info for ksh93, which names its caller (see _common.ksh).  The function is the
# default's; the alias adds the caller's name.  Single quotes: ${.sh.fun-} is read where log.info is written.
shlibs.base
SHLIBS_ALIAS='__log_who=${.sh.fun-} __log_info'
