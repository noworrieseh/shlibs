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
    for f in "$TEST_ROOT/lib/docopt/cmd" "$TEST_ROOT/shlibs" "$TEST_ROOT/lib/cmd/shlibs"; do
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

test_perf() {
    printf '#!/bin/sh\n# Usage:\n#   prog list\n#   prog add <url>\n\nrest\n' > script
    assert_perf 500 50 'docopt.read script'
}
