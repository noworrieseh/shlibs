# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# No library calls lib/cmd (lib/cmd/DESIGN.md): no file in lib outside lib/cmd names a cmd.* function or a
# __cmd_* helper, whether in a call or a shlibs.import.  cmd.* functions are for scripts and for the
# shlibs command links; a library uses the function underneath (fs.file.copyout, fs.file.mktemp,
# io.fd.copyall, fs.file.read, regex.match ...), and the cmd.* front end calls that too.  Lines that are
# only a comment, and DESIGN.md files, may name them.

# Left out on purpose: modules that are not part of the library (AGENTS.md).
_exempt='lib/hellorld
lib/canada'

# cmd.NAME or __cmd_NAME as a word of its own: not part of a longer name (net.cmd.x, my_cmd.x), a
# path (lib/cmd/curl, $dir/cmd.bash) or a variable ($cmd.x).
_re='(^|[^A-Za-z0-9_./$-])(cmd\.[a-z][A-Za-z0-9_.]*|__cmd_[A-Za-z0-9_]+)'

# _offenders ROOT: the matching lines of the files under ROOT/lib, as FILE:LINE:TEXT relative to ROOT.
_offenders() {
    (cd "$1" && grep -rnIE "$_re" lib --exclude='*.md' 2>/dev/null) |
        grep -v '^lib/cmd/' | grep -vE '^[^:]+:[0-9]+:[[:space:]]*#' |
        while IFS= read -r _l; do
            _f=${_l%%:*}
            _skip=
            for _e in $(printf '%s\n' "$_exempt"); do
                case $_f in "$_e"|"$_e"/*) _skip=1 ;; esac
            done
            [ -n "$_skip" ] || printf '%s\n' "$_l"
        done
}

test_no_library_calls_lib_cmd() {
    _bad=$(_offenders "$TEST_ROOT")
    [ -z "$_bad" ] || fail "lib/cmd called from a library (use the library function underneath it):
$(printf '%s\n' "$_bad" | sed 's/^/    /')"
}

# The check finds a call and an import, and leaves comments, paths and longer names alone.
test_the_check_finds_calls() {
    mkdir -p root/lib/foo root/lib/cmd root/lib/hellorld
    cat >root/lib/foo/bar <<'EOF'
shlibs.import str.lower cmd.cat
# cmd.cat in a comment is fine
. "$dir/cmd.bash"
x=$net.cmd.y
    { cmd.mktemp --var f x.XXXX; } 2>/dev/null
    __cmd_takevar "$@"
EOF
    printf 'cmd.cat x\n' >root/lib/cmd/cat
    printf 'cmd.cat x\n' >root/lib/hellorld/hi
    _got=$(_offenders "$PWD/root" | cut -d: -f1-2 | tr '\n' ' ')
    assert_eq 'lib/foo/bar:1 lib/foo/bar:5 lib/foo/bar:6 ' "$_got"
}
