# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import shell.retvar

# time.stamp for bash 4.2+ (see stamp): printf %()T formats the time without a process, and bash 5's
# EPOCHREALTIME gives the microseconds.  An older bash keeps the default (status 1).
shlibs.base
if shlibs.bashbefore 4 2; then return 0; fi

__time_stamp_kf= __time_stamp_kt= __time_stamp_ks= __time_stamp_kv=

__time_stamp() {
    [ $# -ge 1 ] && [ $# -le 2 ] || return 2
    local __ts_e=${EPOCHREALTIME-} __ts_s=-1 __ts_f=000000000 __ts_v __ts_r __ts_n
    if [ -n "$__ts_e" ]; then
        # the decimal separator follows the locale
        __ts_s=${__ts_e%[.,]*}
        __ts_f=${__ts_e#*[.,]}000
    fi
    if [ "$1" != "$__time_stamp_kf" ]; then
        __time_stamp_fmt "$1" $'\034' __time_stamp_kt
        __time_stamp_kf=$1
        __time_stamp_ks=
    fi
    # bash 4.2-4.4 (no EPOCHREALTIME) formats "now" (-1), which cannot be cached by second
    if [ "$__ts_s" = -1 ] || [ "$__ts_s|${TZ-}" != "$__time_stamp_ks" ]; then
        printf -v __time_stamp_kv "%($__time_stamp_kt)T" "$__ts_s"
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
                __ts_n=${__ts_r:0:1}
                __ts_r=${__ts_r:1}
                __ts_v=$__ts_v${__ts_f:0:$__ts_n}
            done
            __ts_v=$__ts_v$__ts_r
            ;;
    esac
    shell.retvar "${2-}" "$__ts_v"
}
