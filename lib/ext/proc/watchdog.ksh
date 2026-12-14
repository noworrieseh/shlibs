# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.base

# ksh93 does not exec an external command called from a function in a redirected
# background subshell. Make the public alias itself exec the small POSIX-sh
# dispatcher, so the caller's $! is the watchdog process.
__ext_proc_watchdog_script='
case $1 in "sh") ;; *) exit 2 ;; esac
shift
caller=$1
shift
case $caller in parent) ;; ""|*[!0123456789]*) exit 2 ;; esac
s=TERM r= p=0 l=0
while :; do
    case ${1-} in
        -s) [ $# -ge 2 ] || exit 2; s=$2; shift 2
            case $s in ""|*[!ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789]*) exit 2 ;; esac ;;
        -r) [ $# -ge 2 ] || exit 2; r=$2; shift 2
            case $r in ""|*[!0123456789.]*|.*|*.|*..*) exit 2 ;; esac ;;
        -p) p=1; shift ;;
        -l) l=1; shift ;;
        *) break ;;
    esac
done
[ $# -ge 2 ] || exit 2
[ $# -ge 3 ] || [ "$p" = 1 ] || exit 2
t=$1 f=$2
case $t in ""|*[!0123456789.]*|.*|*.|*..*) exit 2 ;; esac
shift 2
for pid do case $pid in ""|*[!0123456789]*) exit 2 ;; esac; done
case $r in "") ;; *)
    whole=${r%%.*}
    if ! sleep 0.001 2>/dev/null; then
        case $r in *.*) r=$((${whole:-0} + 1)) ;; esac
    fi ;;
esac
whole=${t%%.*}
if ! sleep 0.001 2>/dev/null; then
    case $t in *.*) t=$((${whole:-0} + 1)) ;; esac
fi
watchdog_parent=$PPID
__wd_targets=$*
if [ "$p" = 1 ]; then
    if [ "$caller" = parent ]; then
        __wd_target=$PPID
    else
        __wd_target=$(/bin/ps -o ppid= -p "$caller" 2>/dev/null) || exit 2
        case $__wd_target in ""|*[!0123456789\ ]*) exit 2 ;; esac
        set -- $__wd_target
        [ $# -eq 1 ] || exit 2
        __wd_target=$1
    fi
    set -- $__wd_targets "$__wd_target"
else
    set -- $__wd_targets
fi
nap() {
    /bin/sh -c "printf \"%s\\n\" \"\$\$\" >\"\$1\"; kill -0 \"\$PPID\" 2>/dev/null || { rm -f \"\$1\"; exit 0; }; exec sleep \"\$2\"" \
        shlibs-ext-watchdog-sleep "$f.sleep" "$1" &
    sp=$!
    while kill -0 "$watchdog_parent" 2>/dev/null; do
        st=$(ps -o stat= -p "$sp" 2>/dev/null)
        case $st in ""|Z*) wait "$sp"; return 0 ;; esac
        sleep 0.02
    done
    kill "$sp" 2>/dev/null
    wait "$sp" 2>/dev/null
    exit 0
}
nap "$t"
rm -f "$f.sleep"
if [ "$l" = 1 ]; then printf "\n" 1<>"$f"; else : >"$f"; fi
kill -s "$s" "$@" 2>/dev/null
[ -z "$r" ] || while sleep "$r" && kill -s "$s" "$@" 2>/dev/null; do :; done
'
case ${KSH_VERSION-} in
    *93u+m*) SHLIBS_ALIAS='exec /bin/sh -c "$__ext_proc_watchdog_script" shlibs-ext-watchdog "${SHLIBS_CFG_ext_proc_watchdog-sh}" "${.sh.pid:-$$}"' ;;
    *) SHLIBS_ALIAS='exec /bin/sh -c "$__ext_proc_watchdog_script" shlibs-ext-watchdog "${SHLIBS_CFG_ext_proc_watchdog-sh}" parent' ;;
esac
