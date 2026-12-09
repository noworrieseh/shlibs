# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
_cmd_file=${_DOCOPT_BASH_HELP_FILE:-$0}
_cmd_dir=${_cmd_file%/*}
[[ $_cmd_dir == "$_cmd_file" ]] && _cmd_dir=.
. "$_cmd_dir/../../shlibs"
unset _cmd_dir

# The parser (lib/docopt/parse) imports what this file also uses: shlibs.compat, data.map.*,
# data.array.*.  str.regex is used by _docopt_cli_mangle, str.squote to emit values and to give <argv>
# back as words.  docopt.iter and docopt.next walk the options docopt.parse set for this command's own usage.
shlibs.import docopt
shlibs.import data.array data.map str.regex str.squote   # data.array.sort orders the keys we print
# scratch arrays for the key order (_docopt_cli_sorted_keys): made once here, emptied on each use
for __docopt_t in __docopt_plain __docopt_counts _DOCOPT_SORTED_KEYS; do
    data.array.isarray "$__docopt_t" || data.array.global "$__docopt_t"
done
unset __docopt_t

_DOCOPT_BASH_VERSION=unknown
docopt.read "$_cmd_file" _DOCOPT_BASH_HELP_TEXT

_docopt_cli_read_stdin() {
    local line data='' first=1
    while IFS= read -r line || [[ -n $line ]]; do
        if ((first)); then first=0; else data+=$'\n'; fi
        data+=$line
    done
    REPLY=$data
}

# The keys of DOCOPT in a fixed order, so the code we print does not depend on how the shell
# lists an array: plain keys (including list elements KEY,N) first, then the list lengths
# (KEY,#), each in byte order.  Built from DOCOPT_NAMES, not data.map.keys, so the order is fixed;
# the two lists are data.array.* arrays, so data.array.sort works the same in every shell.
_docopt_cli_sorted_keys() {
    local name type i n j count
    data.array.clear __docopt_plain __docopt_counts
    data.array.length DOCOPT_NAMES n
    for ((i=0; i<n; i++)); do
        data.array.get DOCOPT_NAMES "$i" name
        data.map.get DOCOPT_TYPE "$name" type
        if [[ $type == list ]]; then
            data.map.get DOCOPT "$name,#" count
            for ((j=0; j<count; j++)); do data.array.append __docopt_plain "$name,$j"; done
            data.array.append __docopt_counts "$name,#"
        else
            data.array.append __docopt_plain "$name"
        fi
    done
    data.array.sort __docopt_plain
    data.array.sort __docopt_counts
    data.array.clear _DOCOPT_SORTED_KEYS
    data.array.length __docopt_plain n
    for ((i=0; i<n; i++)); do data.array.get __docopt_plain "$i" name; data.array.append _DOCOPT_SORTED_KEYS "$name"; done
    data.array.length __docopt_counts n
    for ((i=0; i<n; i++)); do data.array.get __docopt_counts "$i" name; data.array.append _DOCOPT_SORTED_KEYS "$name"; done
}

# _docopt_cli_kind KEY: what KEY of DOCOPT holds, in REPLY: its DOCOPT_TYPE (bool, int, str,
# none), or count (the KEY,# of a list) or elem (a list element KEY,N)
_docopt_cli_kind() {
    if data.map.has DOCOPT_TYPE "$1"; then data.map.get DOCOPT_TYPE "$1" REPLY
    elif [[ $1 == *,'#' ]]; then REPLY=count
    else REPLY=elem
    fi
}

_docopt_cli_mangle() {
    local key=$1 prefix=$2 no_mangle=$3 result
    if ((no_mangle)); then REPLY=$key; return 0; fi
    if [[ $key == -- && -z $prefix ]]; then REPLY=''; return 0; fi
    if [[ $key == - && -z $prefix ]]; then
        printf "docopt.bash: cannot mangle '-' without -G prefix\n" >&2
        return 1
    fi
    if [[ $key == '<'*'>' ]]; then result=${key#<}; result=${result%>}
    elif str.regex "$key" '^-[^-]$' REPLY; then result=${key#-}
    elif [[ $key == --* ]]; then result=${key#--}
    else result=$key
    fi
    result=${result//-/_}
    [[ -n $prefix ]] && result="${prefix}_${result}"
    if ! shlibs.isvarname "$result"; then
        printf "docopt.bash: cannot transform '%s' into a Bash identifier ('%s')\n" "$key" "$result" >&2
        return 1
    fi
    REPLY=$result
}

_docopt_cli_repeated_value_array() {
    local base=$1 i
    if data.map.has DOCOPT_ARG_REPEAT "$base"; then return 0; fi
    if _docopt_option_index "$base"; then
        _docopt_opt "$REPLY"
        [[ $_do_repeat == 1 && $_do_takes == 1 ]] && return 0
    fi
    return 1
}

_docopt_cli_emit_assoc() {
    local name=$1 no_declare=$2 key qkey qvalue value kind s ns
    shlibs.isvarname "$name" || { printf "docopt.bash: invalid Bash identifier: '%s'\n" "$name" >&2; return 1; }
    # Emit shlibs calls, not native associative-array syntax: the caller can eval them in any shell.
    if (( ! no_declare )); then
        printf 'data.map.ismap %s || data.map.global %s\n' "$name" "$name"
        printf 'data.map.clear %s\n' "$name"
    fi
    _docopt_cli_sorted_keys
    data.array.length _DOCOPT_SORTED_KEYS ns
    for ((s=0; s<ns; s++)); do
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
    done
}

_docopt_cli_emit_globals() {
    local prefix=$1 no_mangle=$2 key base value name qvalue count i elem kind s ns
    local used=' '
    _docopt_cli_sorted_keys
    data.array.length _DOCOPT_SORTED_KEYS ns
    for ((s=0; s<ns; s++)); do
        data.array.get _DOCOPT_SORTED_KEYS "$s" key
        _docopt_cli_kind "$key"; kind=$REPLY
        # list elements are emitted with their list
        [[ $kind == elem ]] && continue
        base=$key; data.map.get DOCOPT "$key" value
        [[ $kind == count ]] && base=${key%,'#'}
        _docopt_cli_mangle "$base" "$prefix" "$no_mangle" || return 1
        name=$REPLY
        [[ -z $name ]] && continue
        if [[ $used == *" $name "* ]]; then
            printf "docopt.bash: elements collide at global name '%s'\n" "$name" >&2
            return 1
        fi
        used+="$name "
        case $kind in
            count)
                count=$value
                # The code runs in the caller's scope, like the plain assignments: an array the caller
                # declared (data.array.local NAME) is filled, otherwise it is made global first, as
                # NAME=value makes a scalar global.  data.array.fill then replaces it in every shell, so the
                # output can be eval'd more than once, in dash as well as bash and zsh.
                printf 'data.array.isarray %s || data.array.global %s; data.array.fill %s' "$name" "$name" "$name"
                for ((i=0; i<count; i++)); do
                    data.map.get DOCOPT "$base,$i" elem; str.squote "$elem" qvalue; printf ' %s' "$qvalue"
                done
                printf '\n' ;;
            bool|int) printf '%s=%s\n' "$name" "$value" ;;
            none) printf '%s=\n' "$name" ;;
            *) str.squote "$value" qvalue; printf '%s=%s\n' "$name" "$qvalue" ;;
        esac
    done
}

# _docopt_cli_quote_arg VALUE   data.array.each calls it for each word docopt gave for <argv>: VALUE,
# single-quoted, is added to _docopt_cli_argv, so eval "set -- $_docopt_cli_argv" gives the words back whole
_docopt_cli_quote_arg() {
    str.squote "$1" _docopt_cli_q
    _docopt_cli_argv+=" $_docopt_cli_q"
}

# This command's own options are docopt's too: docopt.parse reads them against the usage block at the top of
# lib/docopt/cmd (_DOCOPT_BASH_HELP_TEXT), as cmd.curl reads its own, and the loop below turns each one it
# set into a variable.  They are parsed options-first, so the ':' (the first word that is no option and no
# option's value) ends them and every word after it is <argv>, the arguments to parse, which docopt hands
# back whole even when a word looks like one of these options.  A usage error is docopt's (status 64): an
# unknown option, no ':', and what no Usage line allows, such as -A with -G or --no-declare without -A.
_docopt_cli_main() {
    local help_msg='' version_msg='' separator='' assoc_name='' prefix=''
    local no_declare=0 no_mangle=0 no_help=0 options_first=0 debug=0
    local input rest key qvalue debug_value i n v type cursor
    local _docopt_cli_argv='' _docopt_cli_q
    # docopts' rules, whatever the caller's docopt.repeat is (it may come from the environment).  The
    # DOCOPT_* settings are for this command's own parse now, and set again below for the arguments' parse
    local SHLIBS_CFG_docopt_repeat=error DOCOPT_NO_HELP=1 DOCOPT_VERSION='' DOCOPT_CLI_MODE=0
    # docopt.parse --var's results for this command's own options: this call's locals, never globals
    data.array.local _docopt_cli_args_NAMES _docopt_cli_vals
    data.map.local _docopt_cli_args _docopt_cli_args_TYPE

    # An option that takes a value must be given one, as far as docopt is concerned.  -h or -V alone is how
    # this command is asked for its help or its version ("With no message"), so that one-word call is
    # answered here; every other form goes to docopt
    if (($# == 1)); then
        case $1 in
            -h|--help) printf '%s\n' "$_DOCOPT_BASH_HELP_TEXT"; return 0 ;;
            -V|--version) printf 'docopt.bash %s\n' "$_DOCOPT_BASH_VERSION"; return 0 ;;
        esac
    fi
    docopt_parse_options_first --var _docopt_cli_args "$_DOCOPT_BASH_HELP_TEXT" "$@" || return $?
    # each option docopt set, in usage order: its type in type, its values (a string's is one) in
    # _docopt_cli_vals; a string's value is also in v
    docopt.iter --var _docopt_cli_args cursor
    while docopt.next cursor key type _docopt_cli_vals; do
        v=
        [[ $type != str ]] || data.array.get _docopt_cli_vals 0 v
        case $key in
            --help) help_msg=$v ;;
            --version) version_msg=$v ;;
            --separator) separator=$v ;;
            --options-first) options_first=1 ;;
            --no-help) no_help=1 ;;
            --no-declare) no_declare=1 ;;
            --no-mangle) no_mangle=1 ;;
            --debug) debug=1 ;;
            -A) assoc_name=$v ;;
            -G) prefix=$v ;;
            '<argv>') data.array.each _docopt_cli_vals _docopt_cli_quote_arg ;;
        esac
    done
    # the arguments to parse become this function's own "$@"
    eval "set -- $_docopt_cli_argv"
    [[ -n $help_msg ]] || { printf '%s\n' "$_DOCOPT_BASH_HELP_TEXT"; return 0; }

    if [[ $help_msg == - && $version_msg == - ]]; then
        [[ -n $separator ]] || { docopt_usage_error 'separator cannot be empty'; return 64; }
        _docopt_cli_read_stdin; input=$REPLY
        [[ $input == *"$separator"* ]] || { docopt_usage_error 'help and version separator not found on stdin'; return 64; }
        help_msg=${input%%"$separator"*}; rest=${input#*"$separator"}
        [[ $rest != *"$separator"* ]] || { docopt_usage_error 'too many help/version sections on stdin'; return 64; }
        version_msg=$rest
    elif [[ $help_msg == - || $version_msg == - ]]; then
        _docopt_cli_read_stdin; input=$REPLY
        [[ $help_msg == - ]] && help_msg=$input
        [[ $version_msg == - ]] && version_msg=$input
    fi

    DOCOPT_NO_HELP=$no_help DOCOPT_VERSION=$version_msg DOCOPT_CLI_MODE=1
    DOCOPT_VERSION_REQUESTED=0 DOCOPT_HELP_OUTPUT=''
    # --var DOCOPT: this file reads DOCOPT, whatever docopt.var is (it may come from the environment)
    if ((options_first)); then
        docopt_parse_options_first --var DOCOPT "$help_msg" "$@" || return $?
    else
        docopt_parse --var DOCOPT "$help_msg" "$@" || return $?
    fi
    if ((DOCOPT_HELP_REQUESTED)) && [[ -n $DOCOPT_HELP_OUTPUT ]]; then
        str.squote "$DOCOPT_HELP_OUTPUT" qvalue
        printf 'echo %s\nexit 0\n' "$qvalue"
        return 0
    fi
    if ((DOCOPT_VERSION_REQUESTED)); then
        str.squote "$version_msg" qvalue
        printf 'echo %s\nexit 0\n' "$qvalue"
        return 0
    fi
    if ((debug)); then
        printf 'docopt.bash debug: parsed arguments\n'
        _docopt_cli_sorted_keys
        data.array.length _DOCOPT_SORTED_KEYS n
        for ((i=0; i<n; i++)); do
            data.array.get _DOCOPT_SORTED_KEYS "$i" key
            data.map.get DOCOPT "$key" debug_value; printf '  %s = %s\n' "$key" "$debug_value"
        done
    fi
    if [[ -n $assoc_name ]]; then _docopt_cli_emit_assoc "$assoc_name" "$no_declare"
    else _docopt_cli_emit_globals "$prefix" "$no_mangle"
    fi
}

if (($# == 0)); then printf '%s\n' "$_DOCOPT_BASH_HELP_TEXT"; exit 0; fi
shlibs.compat _docopt_cli_main "$@"
exit $?
