# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT

# shlibs.source FILE [ARG...]   (see source)   ksh93: the file is rewritten as it is read.
#
# Two ksh93 rules break shlibs code as bash, zsh and dash read it (lib/shlibs/DESIGN.md, "ksh"):
#
# 1. There is no `local`.  `typeset` makes a local only in a `function NAME {` function, and those see
#    variables statically: a callee cannot reach its caller's locals, so `eval "$OUTVAR=..."` (and
#    shell.retvar) would miss them, and a `typeset -n` reference only resolves one call level up.
#    A POSIX function (`NAME() {`) sees its callers' variables as bash does, but has no locals at all.
#    So shlibs keeps POSIX functions and emulates bash's `local` on them: every `local A=1 B` line is
#    rewritten into a save of A and B onto a stack, then `typeset A=1 B`; a function with such a line is
#    renamed NAME__sk, and NAME is defined, just before it, as a wrapper that opens a frame, calls
#    NAME__sk and puts every variable saved since back as it was (__shlibs_kleave).  A callee sees, and
#    can assign, its callers' locals, and a local hides an outer variable of the same name until the
#    function returns, as in bash.  A local declared without a value keeps the outer value, as in dash
#    (portable code never relies on either).  The caller's $? reaches the body (the frame is opened by an
#    assignment written before the call, which does not change it), and a `local` line that reads $?
#    reads the status from before its saves.
# 2. A dot script is parsed whole before any of it runs, so an alias created by an import at the top of
#    the file does not exist yet for the functions below it.  The rewritten file is therefore cut into its
#    top-level commands, and each one is run (eval) before the next is parsed.
#
# Only lines that start with `local` are rewritten (and the first command of a one-line function); a
# `local` elsewhere on a line runs as `typeset` (the alias ./shlibs makes), which is not local in a POSIX
# function: test/unit/shlibs/source.test.sh checks that the ported libraries have none.  A function is
# found by `NAME() {` at the start of a line; the `local` lines up to the end of its body are its own
# (the body ends at a `}` line indented as the definition is; a one-line function ends on its line).
# Here-documents are text, not code.
#
# This file is read by ./shlibs with `.` before any other module, so it does not use `local` itself: the
# rewrite runs in `function` functions (real, static locals; they need nothing from their callers), and
# the parts that must run in the caller's scope are POSIX functions that only use __sk_ globals.

# ---- emulated locals: the runtime -----------------------------------------------------------------
# __sk_n saved entries: __sk_nm[i] the name, __sk_v[i] its value, __sk_s[i] 1 when it was set.  An
# array or map local (data.array.local, data.map.local: their .ksh files push in the caller's frame) is
# __sk_s[i]=p with __sk_v[i] the `typeset -p` of the name before it (empty: it was not set).
# __sk_d frames: __sk_f[k] the __sk_n at which frame k began.  __sk_q: a status a `local` line reads.
case ${KSH_VERSION-} in
    *93u+m*) __sk_flat=1 ;;
    *) typeset -a __sk_f __sk_nm __sk_s __sk_v __sk_ck __sk_cn __sk_ci __sk_cs
       __sk_n=0 __sk_d=0 __sk_q=0 __sk_sd=0 __sk_flat=0 ;;
esac
# __shlibs_kleave STATUS   end the current frame: put back, newest first, every variable saved since it
# began (assigned back, unset when it was not set, or for an array or map unset and remade from its
# `typeset -p`), then return STATUS.
__shlibs_kleave() {
    __sk_r=$1 __sk_t=${__sk_f[--__sk_d]}
    while (( __sk_n > __sk_t )); do
        (( __sk_n-- ))
        case ${__sk_s[__sk_n]} in
            1) eval "${__sk_nm[__sk_n]}=\${__sk_v[__sk_n]}" ;;
            p) unset "${__sk_nm[__sk_n]}"
               [[ -z ${__sk_v[__sk_n]} ]] || eval "${__sk_v[__sk_n]}" ;;
            *) unset "${__sk_nm[__sk_n]}" ;;
        esac
    done
    return $__sk_r
}

# ---- the rewrite ----------------------------------------------------------------------------------
# __shlibs_klocal LINE   the rewrite of one line that starts with `local`, in __sk_line:
#   local a=$1 b "c=x y"; rest   ->   <save a> <save b> <save c> ; typeset a=$1 b "c=x y"; rest
# where <save N> is `__sk_nm[__sk_n]=N __sk_v[__sk_n]=${N-} __sk_s[__sk_n++]=${N+1}` (no call, no eval).
# The words are found as the shell would: quotes, backslashes, $(...) and ${...} keep spaces in a word;
# an unquoted ; & | ) or # ends the declaration.  Options (-i, -a ...) are passed on to typeset.  When
# the declaration reads $?, the saves start with __sk_q=$? and the declaration reads $__sk_q.
function __shlibs_klocal {
    typeset s=$1 pre w q c names= args= tail= nm sv=
    typeset -i depth
    pre=${s%%local*}
    s=${s#"$pre"local}
    while :; do
        s=${s##+([[:space:]])}
        [[ -z $s ]] && break
        case $s in [\;\&\|\)\#]*) tail=$s; break ;; esac
        w= q= depth=0
        while [[ -n $s ]]; do
            c=${s:0:1}
            if [[ -n $q ]]; then
                w+=$c s=${s:1}
                if [[ $c == "$q" ]]; then
                    q=
                elif [[ $q == '"' && $c == '\' ]]; then
                    w+=${s:0:1} s=${s:1}
                fi
                continue
            fi
            case $c in
                \'|\") q=$c ;;
                \\) w+=$c s=${s:1} c=${s:0:1} ;;
                '('|'{') (( depth++ )) ;;
                ')'|'}') (( depth > 0 )) || break; (( depth-- )) ;;
                [[:space:]]|';'|'&'|'|') (( depth > 0 )) || break ;;
            esac
            w+=$c s=${s:1}
        done
        [[ -z $w ]] && { tail=$s; break; }
        args+=" $w"
        case $w in
            -*) ;;
            *=*) names+=" ${w%%=*}" ;;
            *) names+=" $w" ;;
        esac
    done
    if [[ $args == *'$?'* ]]; then
        sv='__sk_q=$? '
        args=${args//'$?'/'$__sk_q'}
    fi
    for nm in $names; do
        sv+="__sk_nm[__sk_n]=$nm __sk_v[__sk_n]=\${$nm-} __sk_s[__sk_n++]=\${$nm+1} "
    done
    if [[ -n $args ]]; then
        __sk_line="$pre${sv}; typeset$args${tail:+ $tail}"
    else
        __sk_line="$pre:${tail:+ $tail}"
    fi
}

# __shlibs_ktransform FILE D   read FILE, rewrite it, and cut it into top-level commands for the source
# at depth D: __sk_ba[D] is the first slot in the flat __sk_ck queue, __sk_cn[D] how many.  Status 1 (and a message) when
# FILE cannot be read.
#
# Pass 1 finds the definitions that have a `local` line of their own, and the lines of here-documents
# (text, not code: a test writes module files with them).  Pass 2 turns each such definition into the
# wrapper and NAME__sk, rewrites the `local` lines, and ends a command where the next line starts at the
# left margin with something that can begin a command and the text so far parses (checked by defining a
# throwaway function with it as the body: parsed, not run).  Comments and blank lines go with the
# command that follows them, so a header comment block costs no checks (each one used to fail).
function __shlibs_ktransform {
    typeset file=$1 line rest name chunk= hd= w open= code=
    typeset -i d=$2 i j n=0 c=0 tabs cur=-1
    typeset -a lines def text wrap
    if [[ ${__sk_kind-} == text ]]; then
        # shlibs.source.text: the text is in __sk_text (a file a bundle carries: lib/shlibs/_bundle)
        __sk_kind=
        while IFS= read -r line || [[ -n $line ]]; do
            lines[n++]=$line
        done <<< "$__sk_text"
        __sk_text=
    elif [[ ! -f $file || ! -r $file ]]; then
        print -u2 -- "shlibs.source: cannot read $file"
        return 1
    else
        while IFS= read -r line || [[ -n $line ]]; do
            lines[n++]=$line
        done < "$file"
    fi
    # pass 1.  open: the definitions whose body is still open, innermost first, as "LINE:INDENT "; cur is
    # the innermost (-1: none)
    for (( i = 0; i < n; i++ )); do
        line=${lines[i]}
        if [[ -n $hd ]]; then
            text[i]=1
            w=${hd%% *}
            if [[ $w == -* ]]; then w=${w#-} line=${line##+($'\t')}; fi
            if [[ $line == "$w" ]]; then hd=${hd#* }; fi
            continue
        fi
        # most lines have none of these: nothing more to find in them (one case, a few us)
        case $line in *'()'*|*local*|*'}'*|*'<<'*) ;; *) continue ;; esac
        if [[ $line == *([[:space:]])[A-Za-z_]*([A-Za-z0-9_])'()'*([[:space:]])'{'* ]]; then
            rest=${line##*([[:space:]])}
            def[i]=${rest%%'()'*}
            w=${line%%[![:space:]]*}
            rest=${rest#*'{'}
            # a body that starts with `local`, or has a data.array.local or data.map.local (they save in
            # the frame of the function that runs them: lib/data/array/local.ksh)
            [[ $rest == *([[:space:]])local@([[:space:]]*|) || $rest == *data.@(array|map).local@([[:space:]]*|) ]] && wrap[i]=1
            # a body that does not end on this line stays open until its `}` line
            if [[ $rest != *'}'*([[:space:]]|';') ]]; then
                open="$i:${#w} $open" cur=i
            fi
        elif [[ $line == *([[:space:]])local@([[:space:]]*|) || $line == *data.@(array|map).local@([[:space:]]*|) ]]; then
            (( cur >= 0 )) && wrap[cur]=1
        elif [[ -n $open && $line == *([[:space:]])'}'*([[:space:]]|';'|'#'*) ]]; then
            w=${line%%[![:space:]]*}
            if [[ ${open%% *} == *:${#w} ]]; then
                open=${open#* }
                cur=${open%%:*}
                [[ -n $open ]] || cur=-1
            fi
        fi
        # here-documents that start on this line: <<WORD, <<-WORD, <<'WORD', <<"WORD" (not <<<, and not
        # a shift: the word must be a name, and a line equal to it must follow)
        rest=$line
        while [[ $rest == *'<<'* ]]; do
            rest=${rest#*'<<'}
            [[ $rest == '<'* ]] && { rest=${rest#'<'}; continue; }
            tabs=0
            [[ $rest == -* ]] && { tabs=1; rest=${rest#-}; }
            rest=${rest##*([[:space:]])}
            rest=${rest#[\'\"]}
            w=${rest%%[!A-Za-z0-9_]*}
            [[ $w == [A-Za-z_]* ]] || continue
            for (( j = i + 1; j < n; j++ )); do
                line=${lines[j]}
                (( tabs )) && line=${line##+($'\t')}
                [[ $line == "$w" ]] && break
            done
            (( j < n )) || continue
            (( tabs )) && w=-$w
            hd+="$w "
        done
    done
    # pass 2
    for (( i = 0; i < n; i++ )); do
        line=${lines[i]} j=i
        # a local line continued with a backslash (`local a=$1 b \` then more names): one line, as the shell
        # reads it, so that every name is saved; the lines it took join this one (j: its index)
        if [[ $line == *'\' && -z ${text[i]-} && ( -n ${wrap[i]-} || $line == *([[:space:]])local@([[:space:]]*|) ) ]]; then
            while [[ $line == *[!\\]'\' ]] && (( i + 1 < n )); do
                line=${line%?}${lines[++i]}
            done
        fi
        if [[ -n ${text[j]-} || $line != *local* && -z ${wrap[j]-} ]]; then
            :
        elif [[ -n ${wrap[j]-} ]]; then
            name=${def[j]}
            rest=${line#*"$name"'()'}
            line="${line%%"$name"'()'*}$name() { __sk_f[__sk_d++]=\$__sk_n ${name}__sk \"\$@\" && __shlibs_kleave 0 || __shlibs_kleave \$?; }; ${name}__sk()$rest"
            rest=${line#*"${name}__sk()"*([[:space:]])'{'}
            if [[ $rest == *([[:space:]])local@([[:space:]]*|) ]]; then
                __shlibs_klocal "$rest"
                line=${line%"$rest"}$__sk_line
            fi
        elif [[ -z ${def[j]-} && $line == *([[:space:]])local@([[:space:]]*|) ]]; then
            __shlibs_klocal "$line"
            line=$__sk_line
        fi
        chunk+=$line$'\n'
        # comments and blank lines join the command after them: a chunk of only those is never checked
        [[ -n $code || $line == ?(*([[:space:]])'#'*) ]] || code=1
        if (( i + 1 < n )); then
            [[ -n $code ]] || continue
            # the next line cannot start a command when it starts with one of these, or with a keyword
            # that continues one.  On its first character, then its first word: a single case with every
            # alternative cost about 15 us a line in ksh93, most of the time a file took.
            rest=${lines[i+1]}
            case ${rest:0:1} in
                ''|[[:space:]]|'#'|'}'|')'|';'|'|'|'&') continue ;;
                [defit]) case ${rest%%[!a-z]*} in fi|done|esac|else|elif|then|do) continue ;; esac ;;
            esac
            command eval "function __shlibs_kcheck {
$chunk
}" 2>/dev/null || continue
        fi
        if (( __sk_flat )); then
            __sk_ck[__sk_next++]=$chunk
            (( c++ ))
        else
            __sk_ck[d][c++]=$chunk
        fi
        chunk= code=
    done
    (( __sk_flat )) && __sk_ba[d]=$(( __sk_next - c ))
    __sk_cn[d]=$c
    unset -f __shlibs_kcheck
    return 0
}

# ---- shlibs.source --------------------------------------------------------------------------------
# __sk_sd is the depth of nested sources (a module imports others while it is read); each depth keeps its
# own commands, position (__sk_ci) and status (__sk_cs).  The commands run in __shlibs_krun, a POSIX
# function: they are in the caller's scope, as `.` would run them, and a `return N` at the file's top
# level returns from it with N.  $? goes on from one command to the next as it would in one file (the
# loader's own steps between them would reset it: `cmd; exit $?` read 0), set by __shlibs_kstatus just
# before each eval; the first command sees the status the caller had.
__shlibs_kstatus() { return "$1"; }
# __shlibs_source_text TEXT [ARG...]   __shlibs_source for code held in a variable, not a file: the text of a
# library file in a standalone script made by `shlibs export` (lib/shlibs/_bundle).  Read as a file is, with
# the same status rules; it ends with a newline or not.  The caller's $? reaches the first command.
__shlibs_source_text() {
    __sk_tq=$?
    __sk_text=$1
    shift
    case $__sk_text in *$'\n') __sk_text=${__sk_text%?} ;; esac
    __sk_kind=text
    __shlibs_kstatus "$__sk_tq"
    __shlibs_source - "$@"
}
__shlibs_source() {
    __sk_source_status=$?
    if (( __sk_flat )); then
        # In 93u+m, declarations at source-file scope can be local to the
        # loader frame. Declare the shared runtime arrays from this POSIX
        # function, which has no function-local scope.
        typeset -a __sk_f __sk_nm __sk_s __sk_v __sk_ck __sk_cn __sk_ci __sk_cs __sk_ba
        if [[ ${__sk_state_initialized-} != 1 ]]; then
            __sk_n=0 __sk_d=0 __sk_sd=0 __sk_next=0 __sk_state_initialized=1
        fi
    fi
    [[ $# -gt 0 ]] || return 2
    (( __sk_sd++ ))
    __sk_cs[__sk_sd]=$__sk_source_status
    (( __sk_flat )) && __sk_ba[__sk_sd]=$__sk_next
    if ! __shlibs_ktransform "$1" $__sk_sd; then
        (( __sk_sd-- ))
        return 1
    fi
    shift
    __shlibs_krun "$@"
    __sk_cs[__sk_sd]=$?
    if (( __sk_flat )); then
        for ((__sk_ci[__sk_sd] = 0; __sk_ci[__sk_sd] < __sk_cn[__sk_sd]; __sk_ci[__sk_sd]++)); do
            unset "__sk_ck[$(( __sk_ba[__sk_sd] + __sk_ci[__sk_sd] ))]"
        done
    else
        unset "__sk_ck[$__sk_sd]"
    fi
    (( __sk_sd-- ))
    return ${__sk_cs[__sk_sd+1]}
}
__shlibs_krun() {
    __sk_ci[__sk_sd]=0
    (( __sk_cn[__sk_sd] )) || return 0               # a file with no commands: 0, as for `.`
    while (( __sk_ci[__sk_sd] < __sk_cn[__sk_sd] )); do
        if (( __sk_flat )); then
            __shlibs_kstatus "${__sk_cs[__sk_sd]}"
            eval "${__sk_ck[$(( __sk_ba[__sk_sd] + __sk_ci[__sk_sd]++ ))]}"
        else
            __shlibs_kstatus "${__sk_cs[__sk_sd]}"
            eval "${__sk_ck[__sk_sd][__sk_ci[__sk_sd]++]}"
        fi
        __sk_cs[__sk_sd]=$?
    done
    return ${__sk_cs[__sk_sd]}
}
