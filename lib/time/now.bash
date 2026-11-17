
# bash 5+: $EPOCHREALTIME (seconds with six decimals) needs no process.  It does not exist
# before bash 5.0, so bash 4.3 and 4.4 use the portable default.
# Written for bash 4.3+: an older bash runs the portable default instead.
#if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/time/now"; return; fi
if shlibs.bashbefore 4 3; then return 1; fi

if [[ -n "${EPOCHREALTIME:-}" ]]; then
    __time_now() {
        if [[ -n "$1" ]]; then
            shlibs.isvarname "$1" || return 2
            # the decimal separator follows the locale: keep the digits only
            printf -v "$1" '%s' "${EPOCHREALTIME//[!0-9]/}"
        else
            printf '%s\n' "${EPOCHREALTIME//[!0-9]/}"
        fi
    }
else
    . "${SHLIBS_LIB}/time/now"
fi
