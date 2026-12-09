# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: docopt

test_extracts_the_usage_block_from_comments() {
    printf '#!/bin/sh\n# Usage:\n#   prog list\n#   prog add <url>\n\nrest of the file\n' > script
    run 'docopt.read script'
    assert_eq "$(printf 'Usage:\n  prog list\n  prog add <url>')" "$(docopt.read script)"
    case "$OUT" in *"rest of the file"*) fail "read past the end of the usage block" ;; esac
}

test_prints_the_closing_empty_line() {
    printf '# Usage:\n#   prog\n\nrest\n' > script
    run 'docopt.read script'
    assert_eq "$(printf 'Usage:\n  prog\n\nX')" "${OUT}X"
}

test_file_without_usage_gives_nothing() {
    printf '#!/bin/sh\necho hi\n' > script
    run 'docopt.read script'
    assert_empty "$OUTL"
    assert_eq 0 "$RC"
}

test_only_the_first_block() {
    printf 'x\n# Usage: a\n#  b\n\n# Usage: c\n' > script
    assert_eq "$(printf 'Usage: a\n b')" "$(docopt.read script)"
}

test_a_bare_hash_line_does_not_end_the_block() {
    printf '# Usage:\n#   prog\n#\n# Options:\n#   -h\n\n' > script
    assert_eq "$(printf 'Usage:\n  prog\n\nOptions:\n  -h')" "$(docopt.read script)"
}

test_one_level_of_markup_removed() {
    printf '# Usage:\n##  two\n#no space\n  not a comment\n\n' > script
    assert_eq "$(printf 'Usage:\n#  two\nno space\n  not a comment')" "$(docopt.read script)"
}

test_last_line_without_newline() {
    printf '# Usage:\n#   prog end' > script
    assert_eq "$(printf 'Usage:\n  prog end')" "$(docopt.read script)"
}

test_keeps_backslashes_and_spaces() {
    printf '# Usage:\n#   prog  \\\\n  -x\t[y]  \n\n' > script
    assert_eq "$(printf 'Usage:\n  prog  \\\\n  -x\t[y]  ')" "$(docopt.read script)"
}

test_outvar_holds_the_same_text() {
    printf '# Usage:\n#   prog list\n\nrest\n' > script
    docopt.read script U
    assert_eq "$(docopt.read script)" "$U"
}

test_same_as_awk_on_real_files() {
    for f in "$TEST_ROOT/lib/cmd/docopts" "$TEST_ROOT/shlibs" "$TEST_ROOT/lib/cmd/shlibs"; do
        [ -f "$f" ] || { fail "no $f"; continue; }
        expect=$(awk 'BEGIN{u=0} /^# Usage:/{if(!u)u=1} {if(u==1){l=$0; sub("^# ","",l); sub("^#","",l); print l}} /^$/{if(u==1)u=2}' "$f")
        assert_eq "$expect" "$(docopt.read "$f")" "$f"
    done
}

test_errors() {
    assert_rc 1 'docopt.read ./no-such-file'
    assert_rc 1 'docopt.read .'
    assert_rc 2 'docopt.read'
    printf '# Usage:\n\n' > script
    assert_rc 2 'docopt.read script "bad name"'
}

# ---- performance ------------------------------------------------------------

# -m: the usage of a library module, found by name (shlibs.text) instead of by path
test_m_reads_the_usage_of_a_module_by_name() {
    mkdir -p lib/pk
    printf '#!/bin/sh\n# Usage:\n#   prog list\n\nrest\n' > lib/pk/tool
    local SHLIBS_LIB=$PWD/lib
    assert_eq "$(printf 'Usage:\n  prog list')" "$(docopt.read -m pk.tool)"
    docopt.read -m pk.tool u
    assert_eq "$(printf 'Usage:\n  prog list')" "$u"
}

test_m_reads_the_init_of_a_package() {
    mkdir -p lib/pk
    printf '# Usage: pk [options]\n\nrest\n' > lib/pk/__init__
    local SHLIBS_LIB=$PWD/lib
    assert_eq "Usage: pk [options]" "$(docopt.read -m pk)"
}

test_m_gives_the_same_text_as_the_file() {
    docopt.read -m cmd.curl by_name
    docopt.read "$SHLIBS_LIB/cmd/curl" by_file
    assert_nonempty "$by_name"
    assert_eq "$by_file" "$by_name"
}

test_m_errors() {
    assert_rc 1 'docopt.read -m nolib.nofunc'
    assert_rc 2 'docopt.read -m "bad name"'
    assert_rc 2 'docopt.read -m'
    assert_rc 2 'docopt.read -m pk.tool "a b"'
}

test_perf() {
    printf '#!/bin/sh\n# Usage:\n#   prog list\n#   prog add <url>\n\nrest\n' > script
    assert_perf 500 50 'docopt.read script'
}
