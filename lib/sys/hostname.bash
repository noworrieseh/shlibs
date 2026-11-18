# sys.hostname for bash: $HOSTNAME is set at startup, so the hot path starts no process.
. "${SHLIBS_LIB}/sys/hostname"

__sys_hostname() {
    [ -z "$1" ] || shlibs.isvarname "$1" || return 2
    if [ -n "${HOSTNAME:-}" ]; then
        shlibs.retvar "$1" "$HOSTNAME"
        return 0
    fi
    __sys_hostname_uname "$1"
}
