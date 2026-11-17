
# data.map.local NAME (see local).  bash 4.3+ (local.zsh sources this file): the alias data.map.local is
# `local -A`, so `data.map.local M` is `local -A M` in the calling function.
# Written for bash 4.3+: an older bash runs the portable default instead.
#if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/data/map/local"; return; fi
if shlibs.bashbefore 4 3; then return 1; fi

SHLIBS_ALIAS='local -A'
