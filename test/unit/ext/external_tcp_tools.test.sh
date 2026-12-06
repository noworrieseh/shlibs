# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# All external tool access for TCP connections goes through lib/ext: no file in lib outside lib/ext
# starts nc, ncat or socat as a command.  The command line comes from ext.tcp.connect (net.tcp.tool is
# the setting around it) and net.tcp.helper.open runs whatever command it is given.  The allow-list
# is empty; the second test fails when a listed file no longer needs to be listed.

# Files that still start nc, ncat or socat to connect.  Remove an entry when its file is clean.
_allowed=''

# Nothing is exempt: the helper (net.tcp.helper.open) takes its command as arguments.
_exempt='

'

# A command word: at the start of a line or after ; & | ( ` { or then/do/else/elif/if/while/until/!,
# optionally behind env and VAR=value assignments, and followed by a blank or a closing character.
# Names that only appear in comments, strings after a command word, `command -v perl` or DESIGN.md
# do not match.
_re='(^|[;&|(`{]|[[:space:]](then|do|else|elif|if|while|until|!))[[:space:]]*(env[[:space:]]+)?([A-Za-z_][A-Za-z0-9_]*=[^[:space:]]*[[:space:]]+)*(nc|ncat|socat|netcat)([[:space:]]|[)`;&|]|$)'

# Lines that name the tools without running them: the `nc|ncat|socat)` labels of a case on the setting, and
# the error text "nc, ncat or socat is required".
_ignore='(^|:)[0-9]+:[[:space:]]*(nc|ncat|socat|netcat)(\|(nc|ncat|socat|netcat))*\)|nc, ncat or socat is required'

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

test_no_file_outside_lib_ext_starts_nc_ncat_or_socat() {
    _bad=$(_offenders | while IFS= read -r _f; do
        _listed "$_f" "$_allowed" && continue
        _listed "$_f" "$_exempt" && continue
        printf '  %s:\n' "$_f"
        _lines "$_f" | sed 's/^/    /'
    done)
    [ -z "$_bad" ] || fail "nc, ncat or socat started outside lib/ext (use ext.tcp.connect):
$_bad"
}

test_every_allowed_file_still_uses_one() {
    _found=$(_offenders)
    _stale=$(printf '%s\n' "$_allowed" | while IFS= read -r _f; do
        [ -n "$_f" ] || continue
        _listed "$_f" "$_found" || printf ' %s' "$_f"
    done)
    [ -z "$_stale" ] || fail "no longer starts nc, ncat or socat; remove from _allowed:$_stale"
}

test_the_allowed_files_exist() {
    _gone=$(printf '%s\n%s\n' "$_allowed" "$_exempt" | while IFS= read -r _f; do
        [ -n "$_f" ] || continue
        [ -e "$TEST_ROOT/$_f" ] || printf ' %s' "$_f"
    done)
    [ -z "$_gone" ] || fail "listed but missing:$_gone"
}
