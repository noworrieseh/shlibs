# import: docopts

test_extracts_the_usage_block_from_comments() {
    printf '#!/bin/sh\n# Usage:\n#   prog list\n#   prog add <url>\n\nrest of the file\n' > script
    run 'docopts.read script'
    assert_contains "$OUT" "Usage:"
    assert_contains "$OUT" "  prog list"
    assert_contains "$OUT" "  prog add <url>"
    case "$OUT" in *"rest of the file"*) fail "read past the end of the usage block" ;; esac
}

test_file_without_usage_gives_nothing() {
    printf '#!/bin/sh\necho hi\n' > script
    run 'docopts.read script'
    assert_empty "$OUTL"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    printf '#!/bin/sh\n# Usage:\n#   prog list\n#   prog add <url>\n\nrest\n' > script
    assert_perf 10000 50 'docopts.read script'
}
