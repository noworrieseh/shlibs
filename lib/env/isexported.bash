
# env.isexported for bash 4.3+: see the default.  ${NAME@a} (bash 4.4) gives the attribute letters
# with no process; bash 4.3 has no @a and runs the default's `export -p` match instead.
# Written for bash 4.3+: an older bash runs the portable default instead.
#if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/env/isexported"; return; fi
if shlibs.bashbefore 4 3; then return 1; fi

if (( BASH_VERSINFO[0] > 4 || (BASH_VERSINFO[0] == 4 && BASH_VERSINFO[1] >= 4) )); then
    __env_isexported() {
        shlibs.isvarname "$1" || return 2
        local __eix_a
        eval "[[ -n \"\${$1+x}\" ]]" || return 1
        eval "__eix_a=\${$1@a}"
        [[ "$__eix_a" == *x* ]]
    }
else
    . "${SHLIBS_LIB}/env/isexported"
fi
