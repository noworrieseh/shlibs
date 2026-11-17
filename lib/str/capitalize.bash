
# bash 4+: case conversion expansion.
# Written for bash 4.3+: an older bash runs the portable default instead.
#if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/str/capitalize"; return; fi
if shlibs.bashbefore 4 3; then return 1; fi

__str_capitalize() {
    shlibs.retvar "$2" "${1^}"
}
