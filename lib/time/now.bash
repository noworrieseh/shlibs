
# bash 5+: $EPOCHREALTIME (seconds with six decimals) needs no process.  It does not exist
# before bash 5.0, so bash 4.3 and 4.4 use the portable default.
if [[ -n "${EPOCHREALTIME:-}" ]]; then
    __time_now() {
        if [[ -n "$1" ]]; then
            [[ "$1" =~ ^[a-zA-Z_][a-zA-Z0-9_]*$ ]] || return 2
            # the decimal separator follows the locale: keep the digits only
            printf -v "$1" '%s' "${EPOCHREALTIME//[!0-9]/}"
        else
            printf '%s\n' "${EPOCHREALTIME//[!0-9]/}"
        fi
    }
else
    . "${SHLIBS_LIB}/time/now"
fi
