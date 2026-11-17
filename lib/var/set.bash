
# var.set NAME VALUE   see set. bash 4.3+: printf -v assigns (no eval). From bash 4.4, ${ref@a} on a
# nameref shows NAME's attributes, so a read-only NAME returns 1 before the assignment: bash 5's own
# readonly error would abort the rest of the calling function. bash 4.3 has no @a and gets that error.
# Written for bash 4.3+: an older bash runs the portable default instead.
#if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/var/set"; return; fi
if shlibs.bashbefore 4 3; then return 1; fi

if (( BASH_VERSINFO[0] > 4 || (BASH_VERSINFO[0] == 4 && BASH_VERSINFO[1] >= 4) )); then
    __var_set() {
        [ $# -eq 2 ] || return 2
        shlibs.isvarname "$1" || return 2
        local -n __var_set_ref=$1    # prefixed: a nameref named like NAME would point at itself
        [[ ${__var_set_ref@a} == *r* ]] && return 1
        printf -v "$1" '%s' "$2"
    }
else
    __var_set() {
        [ $# -eq 2 ] || return 2
        shlibs.isvarname "$1" || return 2
        printf -v "$1" '%s' "$2"
    }
fi
