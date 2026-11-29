#!/bin/sh
# docopt as a command, POSIX-sh port of lib/docopt/cmd.  Parses ARGV against docopt
# usage text and prints shell code for the result.  All parsing is done by
# lib/docopt/parse; this file only handles running it as a command: its own options,
# version text, reading the usage from stdin, and the code it emits.
#
# The main lib/docopt/cmd keeps the "# Usage:" comment block and sources this port
# under dash, setting _DOCOPT_BASH_HELP_FILE to its own path.  Fall back to $0 so
# the port also works when run directly.  The block is read with docopt.read.

_cmd_file=${_DOCOPT_BASH_HELP_FILE:-$0}
_cmd_dir=${_cmd_file%/*}
if [ "$_cmd_dir" = "$_cmd_file" ]; then _cmd_dir=.; fi
if [ -r "$_cmd_dir/../../shlibs" ]; then
    . "$_cmd_dir/../../shlibs"
elif [ -r ./shlibs ]; then
    . ./shlibs
elif [ -n "${SHLIBS_LIB:-}" ] && [ -r "${SHLIBS_LIB%/lib}/shlibs" ]; then
    . "${SHLIBS_LIB%/lib}/shlibs"
fi
unset _cmd_dir

# The parser (lib/docopt/parse) imports what this file also uses: shlibs.compat,
# data.map.*, data.array.*.  str.regex is used by _docopt_cli_mangle, str.squote
# to emit values.  Kept to the same import list as the bash/zsh command.
shlibs.import docopt
shlibs.import data.array data.map str.regex str.squote
# scratch arrays for the key order (_docopt_cli_sorted_keys): made once here, emptied on each use
for __docopt_t in __docopt_plain __docopt_counts _DOCOPT_SORTED_KEYS; do
    data.array.isarray "$__docopt_t" || data.array.global "$__docopt_t"
done
unset __docopt_t

_DOCOPT_BASH_VERSION=unknown
if [ -r "$SHLIBS_LIB/docopt/VERSION" ]; then
    IFS= read -r _DOCOPT_BASH_VERSION < "$SHLIBS_LIB/docopt/VERSION"
fi
docopt.read "$_cmd_file" _DOCOPT_BASH_HELP_TEXT

# A literal newline, used to join the lines read from stdin.  POSIX sh has no
# $'...', and a named value is cheaper than a printf subshell per line.
_DOCOPT_CLI_NL='
'

# Replace every '-' in $1 with '_', in REPLY.  POSIX sh has no ${x//-/_}; a
# short case loop is enough for option and argument names.
_docopt_cli_dash_to_underscore() {
    local __dcu_s=$1
    local __dcu_head
    local __dcu_out=''
    while :; do
        case $__dcu_s in
            *-*)
                __dcu_head=${__dcu_s%%-*}
                __dcu_s=${__dcu_s#*-}
                __dcu_out=${__dcu_out}${__dcu_head}_
                ;;
            *)
                __dcu_out=${__dcu_out}${__dcu_s}
                break
                ;;
        esac
    done
    REPLY=$__dcu_out
}

# Is $1 a value that may follow -h/-V (not ':' and not an option-looking word)?
_docopt_cli_is_value_token() {
    [ "$#" -gt 0 ] || return 1
    [ "$1" != : ] || return 1
    case $1 in
        -) return 0 ;;
        -*) return 1 ;;
        *) return 0 ;;
    esac
}

_docopt_cli_read_stdin() {
    local line
    local data=''
    local first=1
    while IFS= read -r line || [ -n "$line" ]; do
        if [ "$first" = 1 ]; then
            first=0
        else
            data=$data$_DOCOPT_CLI_NL
        fi
        data=$data$line
    done
    REPLY=$data
}

# The keys of DOCOPT in a fixed order, so the code we print does not depend on how the shell
# lists an array: plain keys (including list elements KEY,N) first, then the list lengths
# (KEY,#), each in byte order.  Built from DOCOPT_NAMES, not data.map.keys, so the order is fixed;
# the two lists are data.array.* arrays, so data.array.sort works the same in every shell.
_docopt_cli_sorted_keys() {
    local name
    local type
    local i
    local n
    local j
    local count
    data.array.clear __docopt_plain __docopt_counts
    data.array.length DOCOPT_NAMES n
    i=0
    while [ "$i" -lt "$n" ]; do
        data.array.get DOCOPT_NAMES "$i" name
        data.map.get DOCOPT_TYPE "$name" type
        if [ "$type" = list ]; then
            data.map.get DOCOPT "$name,#" count
            j=0
            while [ "$j" -lt "$count" ]; do
                data.array.append __docopt_plain "$name,$j"
                j=$((j + 1))
            done
            data.array.append __docopt_counts "$name,#"
        else
            data.array.append __docopt_plain "$name"
        fi
        i=$((i + 1))
    done
    data.array.sort __docopt_plain
    data.array.sort __docopt_counts
    data.array.clear _DOCOPT_SORTED_KEYS
    data.array.length __docopt_plain n
    i=0
    while [ "$i" -lt "$n" ]; do
        data.array.get __docopt_plain "$i" name
        data.array.append _DOCOPT_SORTED_KEYS "$name"
        i=$((i + 1))
    done
    data.array.length __docopt_counts n
    i=0
    while [ "$i" -lt "$n" ]; do
        data.array.get __docopt_counts "$i" name
        data.array.append _DOCOPT_SORTED_KEYS "$name"
        i=$((i + 1))
    done
}

# _docopt_cli_kind KEY: what KEY of DOCOPT holds, in REPLY: its DOCOPT_TYPE (bool, int, str,
# none), or count (the KEY,# of a list) or elem (a list element KEY,N)
_docopt_cli_kind() {
    if data.map.has DOCOPT_TYPE "$1"; then
        data.map.get DOCOPT_TYPE "$1" REPLY
    else
        case $1 in
            *,\#) REPLY=count ;;
            *) REPLY=elem ;;
        esac
    fi
}

_docopt_cli_mangle() {
    local key=$1
    local prefix=$2
    local no_mangle=$3
    local result
    if [ "$no_mangle" -ne 0 ]; then REPLY=$key; return 0; fi
    if [ "$key" = -- ] && [ -z "$prefix" ]; then REPLY=''; return 0; fi
    if [ "$key" = - ] && [ -z "$prefix" ]; then
        printf "docopt.bash: cannot mangle '-' without -G prefix\n" >&2
        return 1
    fi
    case $key in
        "<"*">")
            result=${key#<}
            result=${result%>}
            ;;
        *)
            if str.regex "$key" '^-[^-]$' REPLY; then
                result=${key#-}
            else
                case $key in
                    --*) result=${key#--} ;;
                    *) result=$key ;;
                esac
            fi
            ;;
    esac
    _docopt_cli_dash_to_underscore "$result" || return 1
    result=$REPLY
    if [ -n "$prefix" ]; then result="${prefix}_${result}"; fi
    if ! shlibs.isvarname "$result"; then
        printf "docopt.bash: cannot transform '%s' into a Bash identifier ('%s')\n" "$key" "$result" >&2
        return 1
    fi
    REPLY=$result
}

_docopt_cli_repeated_value_array() {
    local base=$1
    if data.map.has DOCOPT_ARG_REPEAT "$base"; then return 0; fi
    if _docopt_option_index "$base"; then
        _docopt_opt "$REPLY"
        if [ "${_do_repeat:-}" = 1 ] && [ "${_do_takes:-}" = 1 ]; then return 0; fi
    fi
    return 1
}

_docopt_cli_emit_assoc() {
    local name=$1
    local no_declare=$2
    local key
    local qkey
    local qvalue
    local value
    local kind
    local s
    local ns
    shlibs.isvarname "$name" || { printf "docopt.bash: invalid Bash identifier: '%s'\n" "$name" >&2; return 1; }
    # Emit shlibs calls, not native associative-array syntax: the caller can eval them in any shell.
    if [ "$no_declare" -eq 0 ]; then
        printf 'data.map.ismap %s || data.map.global %s\n' "$name" "$name"
        printf 'data.map.clear %s\n' "$name"
    fi
    _docopt_cli_sorted_keys
    data.array.length _DOCOPT_SORTED_KEYS ns
    s=0
    while [ "$s" -lt "$ns" ]; do
        data.array.get _DOCOPT_SORTED_KEYS "$s" key
        str.squote "$key" qkey
        data.map.get DOCOPT "$key" value
        _docopt_cli_kind "$key"; kind=$REPLY
        case $kind in
            bool|int|count) qvalue=$value ;;
            none) qvalue='' ;;
            *) str.squote "$value" qvalue ;;
        esac
        printf 'data.map.set %s %s %s\n' "$name" "$qkey" "$qvalue"
        s=$((s + 1))
    done
}

_docopt_cli_emit_globals() {
    local prefix=$1
    local no_mangle=$2
    local key
    local base
    local value
    local name
    local qvalue
    local count
    local i
    local elem
    local kind
    local s
    local ns
    local used=' '
    _docopt_cli_sorted_keys
    data.array.length _DOCOPT_SORTED_KEYS ns
    s=0
    while [ "$s" -lt "$ns" ]; do
        data.array.get _DOCOPT_SORTED_KEYS "$s" key
        _docopt_cli_kind "$key"; kind=$REPLY
        # list elements are emitted with their list
        [ "$kind" = elem ] && { s=$((s + 1)); continue; }
        base=$key
        data.map.get DOCOPT "$key" value
        if [ "$kind" = count ]; then base=${key%,\#}; fi
        _docopt_cli_mangle "$base" "$prefix" "$no_mangle" || return 1
        name=$REPLY
        if [ -z "$name" ]; then s=$((s + 1)); continue; fi
        case $used in
            *" $name "*)
                printf "docopt.bash: elements collide at global name '%s'\n" "$name" >&2
                return 1
                ;;
        esac
        used=$used$name' '
        case $kind in
            count)
                count=$value
                # The code runs in the caller's scope, like the plain assignments: an array the caller
                # declared (data.array.local NAME) is filled, otherwise it is made global first, as
                # NAME=value makes a scalar global.  data.array.fill then replaces it in every shell, so the
                # output can be eval'd more than once, in dash as well as bash and zsh.
                printf 'data.array.isarray %s || data.array.global %s; data.array.fill %s' "$name" "$name" "$name"
                i=0
                while [ "$i" -lt "$count" ]; do
                    data.map.get DOCOPT "$base,$i" elem
                    str.squote "$elem" qvalue
                    printf ' %s' "$qvalue"
                    i=$((i + 1))
                done
                printf '\n'
                ;;
            bool|int) printf '%s=%s\n' "$name" "$value" ;;
            none) printf '%s=\n' "$name" ;;
            *) str.squote "$value" qvalue; printf '%s=%s\n' "$name" "$qvalue" ;;
        esac
        s=$((s + 1))
    done
}

_docopt_cli_main() {
    local help_msg=''
    local version_msg=''
    local separator='----'
    local assoc_name=''
    local prefix=''
    local no_declare=0
    local no_mangle=0
    local no_help=0
    local options_first=0
    local debug=0
    local colon_seen=0
    local token
    local input
    local rest
    local key
    local qvalue
    local debug_value
    local i
    local n
    # after the ':' the rest of "$@" are the arguments to parse (nothing below shifts them)
    while [ "$#" -gt 0 ]; do
        token=$1; shift
        if [ "$token" = : ]; then colon_seen=1; break; fi
        case $token in
            -h|--help)
                if _docopt_cli_is_value_token "$@"; then help_msg=$1; shift
                else printf '%s\n' "$_DOCOPT_BASH_HELP_TEXT"; return 0; fi ;;
            -h=*) help_msg=${token#-h=} ;;
            --help=*) help_msg=${token#--help=} ;;
            -V|--version)
                if _docopt_cli_is_value_token "$@"; then version_msg=$1; shift
                else printf 'docopt.bash %s\n' "$_DOCOPT_BASH_VERSION"; return 0; fi ;;
            -V=*) version_msg=${token#-V=} ;;
            --version=*) version_msg=${token#--version=} ;;
            -s|--separator)
                [ "$#" -gt 0 ] || { docopt_usage_error "missing value for $token"; return 64; }
                separator=$1; shift ;;
            -s=*) separator=${token#-s=} ;;
            --separator=*) separator=${token#--separator=} ;;
            -O|--options-first) options_first=1 ;;
            -H|--no-help) no_help=1 ;;
            -A)
                [ "$#" -gt 0 ] || { docopt_usage_error 'missing value for -A'; return 64; }
                assoc_name=$1; shift ;;
            -A=*) assoc_name=${token#-A=} ;;
            -G)
                [ "$#" -gt 0 ] || { docopt_usage_error 'missing value for -G'; return 64; }
                prefix=$1; shift ;;
            -G=*) prefix=${token#-G=} ;;
            --no-declare) no_declare=1 ;;
            --no-mangle) no_mangle=1 ;;
            --debug) debug=1 ;;
            *) docopt_usage_error "unknown docopt.bash option: $token"; return 64 ;;
        esac
    done
    [ "$colon_seen" -ne 0 ] || { docopt_usage_error "expected ':' before target arguments"; return 64; }
    [ -n "$help_msg" ] || { printf '%s\n' "$_DOCOPT_BASH_HELP_TEXT"; return 0; }
    if [ -n "$assoc_name" ] && [ -n "$prefix" ]; then docopt_usage_error '-A and -G cannot be used together'; return 64; fi

    if [ "$help_msg" = - ] && [ "$version_msg" = - ]; then
        [ -n "$separator" ] || { docopt_usage_error 'separator cannot be empty'; return 64; }
        _docopt_cli_read_stdin; input=$REPLY
        case $input in
            *"$separator"*) ;;
            *) docopt_usage_error 'help and version separator not found on stdin'; return 64 ;;
        esac
        help_msg=${input%%"$separator"*}
        rest=${input#*"$separator"}
        case $rest in
            *"$separator"*) docopt_usage_error 'too many help/version sections on stdin'; return 64 ;;
        esac
        version_msg=$rest
    elif [ "$help_msg" = - ] || [ "$version_msg" = - ]; then
        _docopt_cli_read_stdin; input=$REPLY
        if [ "$help_msg" = - ]; then help_msg=$input; fi
        if [ "$version_msg" = - ]; then version_msg=$input; fi
    fi

    local DOCOPT_NO_HELP="$no_help"
    local DOCOPT_VERSION="$version_msg"
    local DOCOPT_CLI_MODE=1
    # docopts' rules, whatever the caller's docopt.repeat is (it may come from the environment)
    local SHLIBS_CFG_docopt_repeat=error
    DOCOPT_VERSION_REQUESTED=0
    DOCOPT_HELP_OUTPUT=''
    # --var DOCOPT: this file reads DOCOPT, whatever docopt.var is (it may come from the environment)
    if [ "$options_first" -ne 0 ]; then
        docopt_parse_options_first --var DOCOPT "$help_msg" "$@" || return $?
    else
        docopt_parse --var DOCOPT "$help_msg" "$@" || return $?
    fi
    if [ "${DOCOPT_HELP_REQUESTED:-0}" -ne 0 ] && [ -n "$DOCOPT_HELP_OUTPUT" ]; then
        str.squote "$DOCOPT_HELP_OUTPUT" qvalue
        printf 'echo %s\nexit 0\n' "$qvalue"
        return 0
    fi
    if [ "${DOCOPT_VERSION_REQUESTED:-0}" -ne 0 ]; then
        str.squote "$version_msg" qvalue
        printf 'echo %s\nexit 0\n' "$qvalue"
        return 0
    fi
    if [ "$debug" -ne 0 ]; then
        printf 'docopt.bash debug: parsed arguments\n'
        _docopt_cli_sorted_keys
        data.array.length _DOCOPT_SORTED_KEYS n
        i=0
        while [ "$i" -lt "$n" ]; do
            data.array.get _DOCOPT_SORTED_KEYS "$i" key
            data.map.get DOCOPT "$key" debug_value
            printf '  %s = %s\n' "$key" "$debug_value"
            i=$((i + 1))
        done
    fi
    if [ -n "$assoc_name" ]; then
        _docopt_cli_emit_assoc "$assoc_name" "$no_declare"
    else
        _docopt_cli_emit_globals "$prefix" "$no_mangle"
    fi
}

if [ "$#" -eq 0 ]; then printf '%s\n' "$_DOCOPT_BASH_HELP_TEXT"; exit 0; fi
shlibs.compat _docopt_cli_main "$@"
exit $?
