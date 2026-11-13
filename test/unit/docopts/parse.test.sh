# import: docopts
# import: array
. "$TEST_ROOT/test/unit/docopts/_usage.sh"

test_command_with_repeated_argument() {
    xfail_on "zsh" "lib/docopts/parse is the original bash-only parser (docopts/p adds zsh support)"
    xfail_on "bash3" "lib/docopts/parse needs bash 4.2+ (declare -g / declare -A), so docopts cannot load on bash 3"
    docopts.parse "$USAGE_NAVAL" ship new Guardian Titanic
    assert_eq 0 "$?"
    dv ship;        assert_eq true "$DV" "ship"
    dv new;         assert_eq true "$DV" "new"
    dv '<name>,#';  assert_eq 2 "$DV" "<name> count"
    dv '<name>,0';  assert_eq Guardian "$DV" "<name> first"
    dv '<name>,1';  assert_eq Titanic "$DV" "<name> second"
    dv mine;        assert_eq false "$DV" "mine"
}

test_positionals_and_option_value() {
    xfail_on "zsh" "lib/docopts/parse is the original bash-only parser (docopts/p adds zsh support)"
    xfail_on "bash3" "lib/docopts/parse needs bash 4.2+ (declare -g / declare -A), so docopts cannot load on bash 3"
    docopts.parse "$USAGE_NAVAL" ship Boat move 10 20 --speed=7
    assert_eq 0 "$?"
    dv '<name>,0';  assert_eq Boat "$DV"
    dv '<x>';       assert_eq 10 "$DV" "<x>"
    dv '<y>';       assert_eq 20 "$DV" "<y>"
    dv --speed;     assert_eq 7 "$DV" "--speed"
    dv move;        assert_eq true "$DV" "move"
}

test_option_default_value() {
    xfail_on "zsh" "lib/docopts/parse is the original bash-only parser (docopts/p adds zsh support)"
    xfail_on "bash3" "lib/docopts/parse needs bash 4.2+ (declare -g / declare -A), so docopts cannot load on bash 3"
    docopts.parse "$USAGE_NAVAL" ship Boat move 10 20
    dv --speed;     assert_eq 10 "$DV"
}

test_alternative_group_and_flag() {
    xfail_on "zsh" "lib/docopts/parse is the original bash-only parser (docopts/p adds zsh support)"
    xfail_on "bash3" "lib/docopts/parse needs bash 4.2+ (declare -g / declare -A), so docopts cannot load on bash 3"
    docopts.parse "$USAGE_NAVAL" mine set 5 6 --drifting
    assert_eq 0 "$?"
    dv mine;        assert_eq true "$DV" "mine"
    dv set;         assert_eq true "$DV" "set"
    dv remove;      assert_eq false "$DV" "remove"
    dv --drifting;  assert_eq true "$DV" "--drifting"
    dv --moored;    assert_eq false "$DV" "--moored"
}

test_unknown_command_is_a_usage_error() {
    xfail_on "bash3" "lib/docopts/parse needs bash 4.2+ (declare -g / declare -A), so docopts cannot load on bash 3"
    assert_rc 64 "docopts.parse \"\$USAGE_NAVAL\" mine zap 5 6"
}

test_unknown_option_is_a_usage_error() {
    xfail_on "bash3" "lib/docopts/parse needs bash 4.2+ (declare -g / declare -A), so docopts cannot load on bash 3"
    assert_rc 64 "docopts.parse \"\$USAGE_NAVAL\" ship new A --bogus"
    assert_contains "$ERR" "bogus"
}

test_missing_argument_is_a_usage_error() {
    xfail_on "bash3" "lib/docopts/parse needs bash 4.2+ (declare -g / declare -A), so docopts cannot load on bash 3"
    assert_rc 64 "docopts.parse \"\$USAGE_NAVAL\" ship Boat move 10"
}

test_no_usage_section_is_a_usage_error() {
    assert_rc 64 "docopts.parse 'just some text' a b"
}

test_short_option_cluster() {
    xfail_on "zsh" "lib/docopts/parse is the original bash-only parser (docopts/p adds zsh support)"
    xfail_on "bash3" "lib/docopts/parse needs bash 4.2+ (declare -g / declare -A), so docopts cannot load on bash 3"
    docopts.parse $'Usage: tool [-abc] <file>\n\nOptions:\n  -a  A\n  -b  B\n  -c  C\n' -ac x
    assert_eq 0 "$?"
    dv -a; assert_eq true "$DV" "-a"
    dv -b; assert_eq false "$DV" "-b"
    dv -c; assert_eq true "$DV" "-c"
}

test_option_with_separate_value() {
    xfail_on "zsh" "lib/docopts/parse is the original bash-only parser (docopts/p adds zsh support)"
    xfail_on "bash3" "lib/docopts/parse needs bash 4.2+ (declare -g / declare -A), so docopts cannot load on bash 3"
    docopts.parse $'Usage: tool [-o FILE] <in>\n\nOptions:\n  -o FILE  Output [default: a.out]\n' -o out.bin src.c
    dv -o;     assert_eq out.bin "$DV" "-o"
    dv '<in>'; assert_eq src.c "$DV" "<in>"
}

test_double_dash_ends_options() {
    xfail_on "zsh" "lib/docopts/parse is the original bash-only parser (docopts/p adds zsh support)"
    xfail_on "bash3" "lib/docopts/parse needs bash 4.2+ (declare -g / declare -A), so docopts cannot load on bash 3"
    docopts.parse $'Usage: tool [-v] <file>...\n\nOptions:\n  -v  Verbose\n' -- -x y
    assert_eq 0 "$?"
    dv '<file>,#'; assert_eq 2 "$DV" "count"
    dv '<file>,0'; assert_eq -x "$DV" "first"
}

test_state_does_not_leak_between_calls() {
    xfail_on "zsh" "lib/docopts/parse is the original bash-only parser (docopts/p adds zsh support)"
    xfail_on "bash3" "lib/docopts/parse needs bash 4.2+ (declare -g / declare -A), so docopts cannot load on bash 3"
    docopts.parse "$USAGE_NAVAL" ship new A B C
    docopts.parse "$USAGE_NAVAL" ship new X
    dv '<name>,#'; assert_eq 1 "$DV" "count"
    dv '<name>,0'; assert_eq X "$DV" "first"
    dv '<name>,1'; assert_eq "" "$DV" "stale second value"
}

test_help_prints_usage_and_exits() {
    xfail_on "bash3" "lib/docopts/parse needs bash 4.2+ (declare -g / declare -A), so docopts cannot load on bash 3"
    run '( docopts.parse "$USAGE_NAVAL" --help )'
    assert_eq 0 "$RC"
    assert_contains "$OUT" "Usage:"
}
