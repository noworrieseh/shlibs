# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# Callers use the topic functions (ext.fs.remove, ext.text.groups, ext.tcp.connect, ...), never a tool library's
# function (ext.tool.rm.remove, ext.tool.perl.dump, ext.tool.nc.connect, ...).  A tool library is a directory of
# lib/ext/tool with an avail file.  Only lib/ext itself, where the topic functions live, calls them.

# The topics of lib/ext (a topic may have an avail of its own, as ext.tcp does).
_topics=' bytes time tcp fs proc sys text tls '

# Files that still call a tool library; empty when every topic is converted.  Remove an entry when its file is clean.
_allowed=''

_toollibs() {
    (cd "$TEST_ROOT/lib/ext/tool" && for _d in */; do
        _d=${_d%/}
        [ -f "$_d/avail" ] || continue
        printf '%s\n' "$_d"
    done)
}

_offenders() {
    _alt=$(_toollibs | tr '\n' '|'); _alt=${_alt%|}
    [ -n "$_alt" ] || return 0
    (cd "$TEST_ROOT" && grep -rnIE "ext\.tool\.($_alt)\.[A-Za-z_]+" lib --exclude='*.md' --exclude-dir=ext 2>/dev/null) |
        grep -vE '^[^:]+:[0-9]+:[[:space:]]*#' | cut -d: -f1 | sort -u
}

_listed() { case "
$2
" in *"
$1
"*) return 0 ;; esac; return 1; }

test_no_file_outside_lib_ext_calls_a_tool_library() {
    _bad=$(_offenders | while IFS= read -r _f; do
        _listed "$_f" "$_allowed" || printf ' %s' "$_f"
    done)
    [ -z "$_bad" ] || fail "calls a tool library function; use the topic function:$_bad"
}

test_every_allowed_file_still_calls_one() {
    _found=$(_offenders)
    _stale=$(printf '%s\n' "$_allowed" | while IFS= read -r _f; do
        [ -n "$_f" ] || continue
        _listed "$_f" "$_found" || printf ' %s' "$_f"
    done)
    [ -z "$_stale" ] || fail "no longer calls a tool library; remove from _allowed:$_stale"
}
