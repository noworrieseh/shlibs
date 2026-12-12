# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import shell.retvar

# time.stamp for zsh (see stamp): zsh/datetime's epochtime (seconds, nanoseconds) and strftime, no
# process.
shlibs.base
zmodload -F zsh/datetime b:strftime p:epochtime 2>/dev/null

__time_stamp_kf= __time_stamp_kt= __time_stamp_ks= __time_stamp_kv=

__time_stamp() {
    setopt localoptions noksharrays
    [ $# -ge 1 ] && [ $# -le 2 ] || return 2
    local __ts_s=${epochtime[1]} __ts_f=000000000${epochtime[2]} __ts_v __ts_r __ts_n
    __ts_f=${__ts_f[-9,-1]}
    if [ "$1" != "$__time_stamp_kf" ]; then
        __time_stamp_fmt "$1" $'\034' __time_stamp_kt
        __time_stamp_kf=$1
        __time_stamp_ks=
    fi
    if [ "$__ts_s|${TZ-}" != "$__time_stamp_ks" ]; then
        strftime -s __time_stamp_kv "$__time_stamp_kt" "$__ts_s"
        __time_stamp_ks="$__ts_s|${TZ-}"
    fi
    __ts_v=$__time_stamp_kv
    case $__ts_v in
        *$'\034'*)
            __ts_r=$__ts_v __ts_v=
            while :; do
                case $__ts_r in *$'\034'*) ;; *) break ;; esac
                __ts_v=$__ts_v${__ts_r%%$'\034'*}
                __ts_r=${__ts_r#*$'\034'}
                __ts_n=${__ts_r[1]}
                __ts_r=${__ts_r[2,-1]}
                __ts_v=$__ts_v${__ts_f[1,$__ts_n]}
            done
            __ts_v=$__ts_v$__ts_r
            ;;
    esac
    shell.retvar "${2-}" "$__ts_v"
}
