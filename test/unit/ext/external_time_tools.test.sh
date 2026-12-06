# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# All external tool access for time goes through lib/ext (see time.md, "Objective"): no file in lib
# outside lib/ext starts date, perl or python3 as a command.  The allow-list below is empty; a file
# that must start one of them for a time is added to it with a reason, and the second test fails when
# a listed file no longer needs to be listed, so the list can only shrink.

# Files that still start date, perl or python3 for a time.  Remove an entry when its file is clean.
_allowed=''

# Files that start one of them for something other than a time.  None now.
_exempt=''

# A command word: at the start of a line or after ; & | ( ` { or then/do/else/elif/if/while/until/!,
# optionally behind env and VAR=value assignments, and followed by a blank or a closing character.
# Names that only appear in comments, strings after a command word, `command -v perl` or DESIGN.md
# do not match.
_re='(^|[;&|(`{]|[[:space:]](then|do|else|elif|if|while|until|!))[[:space:]]*(env[[:space:]]+)?([A-Za-z_][A-Za-z0-9_]*=[^[:space:]]*[[:space:]]+)*(date|perl|python3?)([[:space:]]|[)`;&|]|$)'

# _offenders: print the files (relative to the repository) that use one of the tools, one per line.
_offenders() {
    (cd "$TEST_ROOT" && grep -rnIE "$_re" lib --exclude='*.md' --exclude-dir=ext 2>/dev/null) |
        grep -vE '^[^:]+:[0-9]+:[[:space:]]*#' | cut -d: -f1 | sort -u
}

# _lines FILE: the matching lines of one file, for the failure message.
_lines() {
    (cd "$TEST_ROOT" && grep -nIE "$_re" "$1" 2>/dev/null) | grep -vE '^[0-9]+:[[:space:]]*#'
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

test_no_file_outside_lib_ext_starts_date_perl_or_python3() {
    _bad=$(_offenders | while IFS= read -r _f; do
        _listed "$_f" "$_allowed" && continue
        _listed "$_f" "$_exempt" && continue
        printf '  %s:\n' "$_f"
        _lines "$_f" | sed 's/^/    /'
    done)
    [ -z "$_bad" ] || fail "date, perl or python3 started outside lib/ext (use ext.time.*):
$_bad"
}

test_every_allowed_file_still_uses_one() {
    _found=$(_offenders)
    _stale=$(printf '%s\n' "$_allowed" | while IFS= read -r _f; do
        [ -n "$_f" ] || continue
        _listed "$_f" "$_found" || printf ' %s' "$_f"
    done)
    [ -z "$_stale" ] || fail "no longer starts date, perl or python3; remove from _allowed:$_stale"
}

test_the_allowed_files_exist() {
    _gone=$(printf '%s\n%s\n' "$_allowed" "$_exempt" | while IFS= read -r _f; do
        [ -n "$_f" ] || continue
        [ -e "$TEST_ROOT/$_f" ] || printf ' %s' "$_f"
    done)
    [ -z "$_gone" ] || fail "listed but missing:$_gone"
}
