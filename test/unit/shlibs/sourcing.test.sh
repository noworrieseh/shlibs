# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# Library code does not know where the library is stored: it may later come from another source than a
# directory.  Under lib, only the loader's own files (lib/shlibs) read SHLIBS_LIB, and a file is loaded with
# shlibs.import, shlibs.base, shlibs.text and shlibs.path, never sourced by a path.  The exceptions are the
# scripts that are run as commands, so they start shlibs rather than being loaded by it.

# Files that source a file by its path, and why.
#   lib/ext/tool/gnutls/_client   a child process (sh _client ...): it starts shlibs from SHLIBS_SRC, which the
#                                 loader exports
#   lib/cmd/docopts*              docopt as a command: it finds the loader next to itself, or in SHLIBS_SRC
_allowed='lib/ext/tool/gnutls/_client
lib/cmd/docopts
lib/cmd/docopts.bash
lib/cmd/docopts.sh'

# A command word `.` or `source` followed by an argument: at the start of a line or after ; & | ( ` { or
# then/do/else/elif.
_src_re='(^|[;&|(`{]|[[:space:]](then|do|else|elif))[[:space:]]*(\.|source)[[:space:]]+[^[:space:]]'

# _live REGEX: the lines (file:line:text) of the files under lib, outside lib/shlibs, lib/deprecated and the
# DESIGN files, that match REGEX and are not comments
_live() {
    ( cd "$TEST_ROOT" && grep -rnE "$1" lib --exclude-dir=deprecated --exclude-dir=shlibs --exclude=DESIGN.md |
        grep -vE ':[0-9]+:[[:space:]]*#' )
}

test_nothing_outside_lib_shlibs_reads_shlibs_lib() {
    _out=$(_live 'SHLIBS_LIB')
    assert_empty "$_out" "SHLIBS_LIB read outside lib/shlibs: use shlibs.import, shlibs.base, shlibs.text, shlibs.path or shlibs.exists"
}

test_only_the_entry_points_source_a_file_by_its_path() {
    _bad=$(_live "$_src_re" | cut -d: -f1 | sort -u | grep -vxF "$_allowed")
    assert_empty "$_bad" "files that source a path: use shlibs.import or shlibs.base"
}

# the allow-list must not outlive its reasons
test_every_allowed_file_still_sources_a_path() {
    _have=$(_live "$_src_re" | cut -d: -f1 | sort -u)
    _n='
'
    while IFS= read -r _f; do
        case "$_n$_have$_n" in
            *"$_n$_f$_n"*) ;;
            *) fail "$_f no longer sources a file by its path: remove it from _allowed" ;;
        esac
    done <<EOF
$_allowed
EOF
}
