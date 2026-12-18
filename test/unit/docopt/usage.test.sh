# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: docopt

D='
Usage:
  prog add <url> [--force]

Options:
  --force  overwrite
'
T='Usage:
  prog add <url> [--force]

Options:
  --force  overwrite'

test_prints_without_the_surrounding_empty_lines() {
    # one newline at the end, as -h prints it
    run "docopt.usage \"\$D\""; assert_eq 0 "$RC"; assert_eq "$T
" "$OUT"
}
test_into_a_variable() {
    docopt.usage "$D" V; assert_eq 0 $?; assert_eq "$T" "$V"
    docopt.usage "$T" V; assert_eq "$T" "$V" "a DOC with no empty lines around it is unchanged"
}
test_inner_empty_lines_are_kept() {
    docopt.usage "$D" V
    case $V in *'

Options:'*) ;; *) fail 'the empty line before Options: is gone' ;; esac
}
test_empty_doc() { docopt.usage '' V; assert_eq '' "$V"; docopt.usage '

' V; assert_eq '' "$V"; }
test_wrong_arguments() {
    run "docopt.usage"; assert_eq 2 "$RC"
    run "docopt.usage a b c"; assert_eq 2 "$RC"
    run "docopt.usage a 'not a name'"; assert_eq 2 "$RC"
}
# docopt.parse prints its -h/--help with docopt.usage: the same text
test_parse_help_is_docopt_usage() {
    # (in a subshell: it exits)
    run "( docopt.parse \"\$D\" --help )"; assert_eq 0 "$RC"; assert_eq "$T
" "$OUT"
    DOCOPT_CLI_MODE=1; docopt.parse "$D" -h; unset DOCOPT_CLI_MODE
    assert_eq "$T" "$DOCOPT_HELP_OUTPUT"
}
test_perf() {
    case $TEST_SHELL in bash3|dash) _budget=200 ;; *) _budget=100 ;; esac
    assert_perf "$_budget" 500 'docopt.usage "$D" V'
}
