# import: docopts

test_file_without_usage_fails() {
    printf '#!/bin/sh\necho hi\n' > script
    assert_rc 1 'docopts.docopts script a b'
}

test_prints_usage_when_no_arguments_are_given() {
    printf '# Usage:\n#   prog list\n\n' > script
    run 'docopts.docopts script'
    assert_eq 1 "$RC"
    assert_contains "$OUT" "prog list"
}

test_parses_arguments_against_the_files_usage() {
    xfail_on "all" "docopts.docopts reads \$DOCOPT_READ, which docopts.read never sets"
    printf '# Usage:\n#   prog list\n#   prog add <url>\n\n' > script
    docopts.docopts script add http://x >/dev/null 2>&1
    assert_eq 0 "$?"
    assert_eq http://x "${DOCOPT[<url>]}"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    printf '# Usage:\n#   prog list\n\n' > script
    assert_perf 10000 10 'docopts.docopts script'
}
