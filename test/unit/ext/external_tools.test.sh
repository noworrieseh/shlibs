# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# Every external command goes through lib/ext: no file in lib outside lib/ext starts one of the tools below
# as a command (rm, mv, sed, sleep, openssl, od, ...).  Topics: ext.fs, ext.proc, ext.sys, ext.text, ext.bytes,
# ext.time, ext.tcp, ext.tool.openssl.  The allow-list is empty; the second test fails when a listed file no
# longer needs to be listed.  Builtins (kill, wait, read, printf, command -v) are not external.

# Files that still start one of the tools.  Remove an entry when its file is clean.
_allowed=''

# Exempt on purpose (see lib/ext/DESIGN.md): the bootstrap and bundler run before or beside the library loader
# and so cannot import ext functions.
# lib/time/sleep.ksh runs `sleep`, which is a ksh93 builtin (no process), not the program.
_exempt='lib/shlibs/install
lib/shlibs/getfunc
lib/shlibs/hasfunc
lib/shlibs/which
lib/shlibs/_bundle
lib/time/sleep.ksh'

_tools='rm|mv|cp|mkdir|rmdir|chmod|touch|mkfifo|cat|find|readlink|stat|ls|ln|sleep|ps|sed|tr|awk|grep|cut|sort|head|tail|wc|uniq|id|uname|getconf|nproc|sysctl|dmidecode|kenv|date|openssl|curl|wget|python3|perl|od|dd|hexdump|xxd|basename|dirname|mktemp|tee|expr|nc|ncat|socat|timeout|xargs|sync|hostname|whoami'

# A command word: at the start of a line or after ; & | ( ` { or then/do/else/elif/if/while/until/!,
# optionally behind env and VAR=value assignments, and followed by a blank or a closing character.
# Names that only appear in comments, strings after a command word, `command -v perl` or DESIGN.md
# do not match.
_re='(^|[;&|(`{]|[[:space:]](then|do|else|elif|if|while|until|!))[[:space:]]*(env[[:space:]]+)?([A-Za-z_][A-Za-z0-9_]*=[^[:space:]'"'"'"]*[[:space:]]+)*(exec[[:space:]]+|command[[:space:]]+)?('"$_tools"')([[:space:]]|[`;\&]|$)'

# Lines to leave out (a regular expression that matches no line): no case label or message names od or dd.
_ignore='curl fetches each|engine; openssl only|openssl\\ \*\)'

# _offenders: print the files (relative to the repository) that use one of the tools, one per line.
_offenders() {
    (cd "$TEST_ROOT" && grep -rnIE "$_re" lib --exclude='*.md' --exclude-dir=ext 2>/dev/null) |
        grep -vE '^[^:]+:[0-9]+:[[:space:]]*#' | grep -vE "$_ignore" | cut -d: -f1 | sort -u
}

# _lines FILE: the matching lines of one file, for the failure message.
_lines() {
    (cd "$TEST_ROOT" && grep -nIE "$_re" "$1" 2>/dev/null) | grep -vE '^[0-9]+:[[:space:]]*#' | grep -vE "$_ignore"
}

_listed() { # _listed NAME LIST: status 0 when NAME is a line of LIST
    case "
$2
" in *"
$1
"*) return 0 ;; esac
    return 1
}

# The loops read lines from a pipe, not from an unquoted variable, because zsh does not split one and
# the tests run in every shell.  They print their findings, so a subshell loses nothing.

test_no_file_outside_lib_ext_starts_an_external_tool() {
    _bad=$(_offenders | while IFS= read -r _f; do
        _listed "$_f" "$_allowed" && continue
        _listed "$_f" "$_exempt" && continue
        printf '  %s:\n' "$_f"
        _lines "$_f" | sed 's/^/    /'
    done)
    [ -z "$_bad" ] || fail "an external tool started outside lib/ext (use the ext.fs, ext.proc, ext.sys, ext.text, ext.bytes, ext.time, ext.tcp or ext.tool.openssl function for it):
$_bad"
}

test_every_allowed_file_still_uses_one() {
    _found=$(_offenders)
    _stale=$(printf '%s\n' "$_allowed" | while IFS= read -r _f; do
        [ -n "$_f" ] || continue
        _listed "$_f" "$_found" || printf ' %s' "$_f"
    done)
    [ -z "$_stale" ] || fail "no longer starts an external tool; remove from _allowed:$_stale"
}

test_the_allowed_files_exist() {
    _gone=$(printf '%s\n%s\n' "$_allowed" "$_exempt" | while IFS= read -r _f; do
        [ -n "$_f" ] || continue
        [ -e "$TEST_ROOT/$_f" ] || printf ' %s' "$_f"
    done)
    [ -z "$_gone" ] || fail "listed but missing:$_gone"
}
