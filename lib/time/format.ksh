# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
shlibs.import str.isdigit ext.time.format shell.retvar

# See format.  ksh93's printf has %(FORMAT)T too (EPOCH given as #EPOCH, the current time as now), which
# formats without a process; but it is ksh's own formatter, not strftime(3), and it is used only where
# the two were found to agree (every conversion compared with date(1) on macOS):
#
# - local time with TZ unset (the system's zone).  ksh93 has its own zone tables (America/Vancouver in
#   November comes out as MST), and after formatting in UTC0 it stays in UTC for good, even when TZ is
#   set again: UTC (formatutc) and any TZ go to ext.time.format, as the default does;
# - a FORMAT whose conversions are %a %A %b %B %c %C %d %D %e %F %g %G %h %H %I %j %m %M %n %p %r %R %s
#   %S %t %T %u %U %V %w %W %x %X %y %Y %z %Z %%, with the flags - _ 0 E O (ksh's %k, %l and %P are
#   other things, a width such as %5Y is not read as strftime does), and no \ or ) (printf would read
#   them in its own format);
# - an EPOCH that is not negative (ksh93 refuses one; bash's %()T gives -1 and -2 a meaning of its own).
#
# Everything else is ext.time.format, one process.  The . after the text keeps a trailing newline (%n)
# that $(...) would drop; $(...) of a builtin starts no process in ksh93.
__time_format_impl() {
    [ -z "$3" ] || shlibs.isvarname "$3" || return 2
    local __tf_a __tf_v
    case $1 in
        '') __tf_a=now ;;
        *) str.isdigit "${1#-}" || return 2; __tf_a=#$1 ;;
    esac
    __tf_v=${2//%?([-_0EO])[aAbBcCdDeFgGhHIjmMnprRsStTuUVwWxXyYzZ%]/}
    if [[ $4 = 1 || -n ${TZ+x} || $1 == -* || $__tf_v == *[%\\\)]* ]]; then
        if [ "$4" = 1 ]; then
            ext.time.format -u "$1" "$2" "$3"
        else
            ext.time.format "$1" "$2" "$3"
        fi
        return
    fi
    __tf_v=$(printf "%($2)T." "$__tf_a") || return 1
    shell.retvar "$3" "${__tf_v%.}"
}

__time_format() {
    __time_format_impl "$1" "$2" "$3" 0
}
