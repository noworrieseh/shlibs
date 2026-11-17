# bash: printf's %(FORMAT)T formats the time without a process.

# Written for bash 4.3+: an older bash runs the portable default instead.
#if shlibs.bashbefore 4 3; then . "${SHLIBS_LIB}/time/format"; return; fi
if shlibs.bashbefore 4 3; then return 1; fi

__time_format_impl() {
    [ -z "$3" ] || shlibs.isvarname "$3" || return 2
    local __tf_e __tf_rc __tf_now __tf_v
    case $1 in
        '') __tf_e=-1; __tf_now=1 ;;
        *)
            case ${1#-} in
                ''|*[!0123456789]*) return 2 ;;
            esac
            __tf_e=$1
            __tf_now=0
            ;;
    esac
    if [ "$__tf_now" = 0 ]; then
        case $__tf_e in
            -[0-9]*)
                # printf %()T treats -1 and -2 as special values, so negative epochs use perl.
                __tf_v=$(TF_EPOCH=$__tf_e TF_FMT=$2 TF_UTC=$4 perl -MPOSIX -e '
                    my @t = $ENV{TF_UTC} ? gmtime($ENV{TF_EPOCH}) : localtime($ENV{TF_EPOCH});
                    print POSIX::strftime($ENV{TF_FMT}, @t);
                ' 2>/dev/null) || return 1
                shlibs.retvar "$3" "$__tf_v"
                return
                ;;
        esac
    fi
    if [ -n "$3" ]; then
        if [ "$4" = 1 ]; then
            TZ=UTC0 printf -v "$3" "%($2)T" "$__tf_e"
        else
            printf -v "$3" "%($2)T" "$__tf_e"
        fi
    else
        if [ "$4" = 1 ]; then
            TZ=UTC0 printf "%($2)T\n" "$__tf_e"
        else
            printf "%($2)T\n" "$__tf_e"
        fi
    fi
    __tf_rc=$?
    return "$__tf_rc"
}

__time_format() {
    __time_format_impl "$1" "$2" "$3" 0
}
