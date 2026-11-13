# import: docopts
# import: map
. "$TEST_ROOT/test/unit/docopts/_usage.sh"

test_command_with_repeated_argument() {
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
    docopts.parse "$USAGE_NAVAL" ship Boat move 10 20 --speed=7
    assert_eq 0 "$?"
    dv '<name>,0';  assert_eq Boat "$DV"
    dv '<x>';       assert_eq 10 "$DV" "<x>"
    dv '<y>';       assert_eq 20 "$DV" "<y>"
    dv --speed;     assert_eq 7 "$DV" "--speed"
    dv move;        assert_eq true "$DV" "move"
}

test_option_default_value() {
    docopts.parse "$USAGE_NAVAL" ship Boat move 10 20
    dv --speed;     assert_eq 10 "$DV"
}

test_alternative_group_and_flag() {
    docopts.parse "$USAGE_NAVAL" mine set 5 6 --drifting
    assert_eq 0 "$?"
    dv mine;        assert_eq true "$DV" "mine"
    dv set;         assert_eq true "$DV" "set"
    dv remove;      assert_eq false "$DV" "remove"
    dv --drifting;  assert_eq true "$DV" "--drifting"
    dv --moored;    assert_eq false "$DV" "--moored"
}

test_unknown_command_is_a_usage_error() {
    assert_rc 64 "docopts.parse \"\$USAGE_NAVAL\" mine zap 5 6"
}

test_unknown_option_is_a_usage_error() {
    assert_rc 64 "docopts.parse \"\$USAGE_NAVAL\" ship new A --bogus"
    assert_contains "$ERR" "bogus"
}

test_missing_argument_is_a_usage_error() {
    assert_rc 64 "docopts.parse \"\$USAGE_NAVAL\" ship Boat move 10"
}

test_no_usage_section_is_a_usage_error() {
    assert_rc 64 "docopts.parse 'just some text' a b"
}

test_short_option_cluster() {
    docopts.parse $'Usage: tool [-abc] <file>\n\nOptions:\n  -a  A\n  -b  B\n  -c  C\n' -ac x
    assert_eq 0 "$?"
    dv -a; assert_eq true "$DV" "-a"
    dv -b; assert_eq false "$DV" "-b"
    dv -c; assert_eq true "$DV" "-c"
}

test_option_with_separate_value() {
    docopts.parse $'Usage: tool [-o FILE] <in>\n\nOptions:\n  -o FILE  Output [default: a.out]\n' -o out.bin src.c
    dv -o;     assert_eq out.bin "$DV" "-o"
    dv '<in>'; assert_eq src.c "$DV" "<in>"
}

test_double_dash_ends_options() {
    # as in Python docopt, -- itself is an argument unless Usage has [--]
    docopts.parse $'Usage: tool [-v] <file>...\n\nOptions:\n  -v  Verbose\n' -- -x y
    assert_eq 0 "$?"
    dv '<file>,#'; assert_eq 3 "$DV" "count"
    dv '<file>,0'; assert_eq -- "$DV" "first"
    dv '<file>,1'; assert_eq -x "$DV" "second"
    dv -v;         assert_eq false "$DV" "-v"
}

test_state_does_not_leak_between_calls() {
    docopts.parse "$USAGE_NAVAL" ship new A B C
    docopts.parse "$USAGE_NAVAL" ship new X
    dv '<name>,#'; assert_eq 1 "$DV" "count"
    dv '<name>,0'; assert_eq X "$DV" "first"
    dv '<name>,1'; assert_eq "" "$DV" "stale second value"
}

test_help_prints_usage_and_exits() {
    run '( docopts.parse "$USAGE_NAVAL" --help )'
    assert_eq 0 "$RC"
    assert_contains "$OUT" "Usage:"
}

# ---- pattern expansion ------------------------------------------------------

USAGE_MISC='Usage:
  prog [-abc] [--level=<n>]... run [<files>...]
  prog [-v...] count
  prog go [(left|right) [fast]] [--] [<rest>...]
  prog (start | stop [--now]) NAME
  prog opt [options] (A|B)

Options:
  -a           A.
  -b           B.
  -c           C.
  --level=<n>  Level.
  -v           Verbose.
  --now        Now.
  -q --quiet   Quiet.
'

test_bracketed_bundle_makes_each_option_optional() {
    docopts.parse "$USAGE_MISC" -b run x y
    assert_eq 0 "$?"
    dv -a; assert_eq false "$DV" "-a"
    dv -b; assert_eq true "$DV" "-b"
    dv -c; assert_eq false "$DV" "-c"
    dv run; assert_eq true "$DV" "run"
    dv '<files>,#'; assert_eq 2 "$DV" "<files> count"
    dv '<files>,1'; assert_eq y "$DV" "<files> second"
}

test_bundle_with_all_options_given() {
    docopts.parse "$USAGE_MISC" -abc run
    assert_eq 0 "$?"
    dv -a; assert_eq true "$DV" "-a"
    dv -c; assert_eq true "$DV" "-c"
    dv '<files>,#'; assert_eq 0 "$DV" "<files> count"
}

test_repeated_option_with_value() {
    docopts.parse "$USAGE_MISC" --level=1 --level 2 run
    assert_eq 0 "$?"
    dv '--level,#'; assert_eq 2 "$DV" "count"
    dv '--level,0'; assert_eq 1 "$DV" "first"
    dv '--level,1'; assert_eq 2 "$DV" "second"
}

test_repeated_flag_counts() {
    docopts.parse "$USAGE_MISC" -vvv count
    assert_eq 0 "$?"
    dv -v; assert_eq 3 "$DV" "-vvv"
    docopts.parse "$USAGE_MISC" -v -v count
    dv -v; assert_eq 2 "$DV" "-v -v"
    docopts.parse "$USAGE_MISC" count
    dv -v; assert_eq 0 "$DV" "none"
}

test_required_group_with_alternatives() {
    docopts.parse "$USAGE_MISC" stop --now N3
    assert_eq 0 "$?"
    dv stop;  assert_eq true "$DV" "stop"
    dv start; assert_eq false "$DV" "start"
    dv --now; assert_eq true "$DV" "--now"
    dv NAME;  assert_eq N3 "$DV" "NAME"
    docopts.parse "$USAGE_MISC" start N1
    dv start; assert_eq true "$DV" "start"
    dv NAME;  assert_eq N1 "$DV" "NAME"
}

test_option_outside_its_branch_is_a_usage_error() {
    assert_rc 64 'docopts.parse "$USAGE_MISC" start --now N'
}

test_mutually_exclusive_options_are_a_usage_error() {
    assert_rc 64 'docopts.parse "$USAGE_NAVAL" mine set 1 2 --moored --drifting'
}

test_options_shortcut_and_upper_case_arguments() {
    docopts.parse "$USAGE_MISC" opt --quiet B
    assert_eq 0 "$?"
    dv opt;     assert_eq true "$DV" "opt"
    dv --quiet; assert_eq true "$DV" "--quiet"
    dv A;       assert_eq B "$DV" "A gets the first positional"
    docopts.parse "$USAGE_MISC" opt -q C
    dv --quiet; assert_eq true "$DV" "-q is --quiet"
}

test_double_dash_in_pattern() {
    docopts.parse "$USAGE_MISC" go -- -x y
    assert_eq 0 "$?"
    dv --;          assert_eq true "$DV" "--"
    dv '<rest>,#';  assert_eq 2 "$DV" "<rest> count"
    dv '<rest>,0';  assert_eq -x "$DV" "<rest> first"
}

test_optional_group_with_nested_alternatives() {
    docopts.parse "$USAGE_MISC" go left fast
    assert_eq 0 "$?"
    dv left; assert_eq true "$DV" "left"
    dv fast; assert_eq true "$DV" "fast"
    dv '<rest>,#'; assert_eq 0 "$DV" "<rest> count"
}

test_bar_outside_a_group_separates_whole_patterns() {
    _u='Usage: prog alt a|b'
    docopts.parse "$_u" alt a
    assert_eq 0 "$?" "prog alt a"
    dv a; assert_eq true "$DV" "a"
    assert_rc 64 'docopts.parse "$_u" alt b'
    assert_rc 64 'docopts.parse "$_u" alt "a|b"'
    assert_rc 0 'docopts.parse "$_u" b'
}

test_argument_name_with_a_space() {
    docopts.parse $'Usage: tool [--out=<file name>] <input file>\n' --out o v
    assert_eq 0 "$?"
    dv '--out';        assert_eq o "$DV" "--out"
    dv '<input file>'; assert_eq v "$DV" "<input file>"
    array.get DOCOPT_NAMES 1 _n; assert_eq '<input file>' "$_n" "DOCOPT_NAMES keeps the space"
}

test_short_option_with_attached_value() {
    docopts.parse $'Usage: tool [-o FILE] <in>\n\nOptions:\n  -o FILE  Output [default: a.out]\n' -oout.bin src.c
    dv -o; assert_eq out.bin "$DV" "-o"
}

test_repeated_argument_before_another_argument() {
    # Python docopt does not backtrack: <src>... takes every argument and <dst> gets none
    assert_rc 64 "docopts.parse 'Usage: cp <src>... <dst>' a b c"
}

test_usage_only_flag_before_an_argument() {
    docopts.parse 'Usage: cp [-r] <src> <dst>' -r a b
    assert_eq 0 "$?"
    dv -r;      assert_eq true "$DV" "-r"
    dv '<src>'; assert_eq a "$DV" "<src>"
}

# ---- Python docopt semantics ------------------------------------------------

# dt KEY: DT = DOCOPT_TYPE[KEY]
dt() { map.get DOCOPT_TYPE "$1" DT; }

test_types_follow_python() {
    docopts.parse $'Usage: p [-v...] [--name=<n>] [--level=<l>] go <x> [<y>...]\n\nOptions:\n  --level=<l>  L [default: 3]\n' -vv go X
    assert_eq 0 "$?"
    dt -v;      assert_eq int "$DT" "-v type";      dv -v; assert_eq 2 "$DV" "-v count"
    dt --name;  assert_eq none "$DT" "--name type"; dv --name; assert_eq "" "$DV" "--name is None"
    dt --level; assert_eq str "$DT" "--level type"; dv --level; assert_eq 3 "$DV" "--level default"
    dt go;      assert_eq bool "$DT" "go type"
    dt '<x>';   assert_eq str "$DT" "<x> type"
    dt '<y>';   assert_eq list "$DT" "<y> type";    dv '<y>,#'; assert_eq 0 "$DV" "<y> empty"
}

test_only_usage_and_shortcut_options_are_in_the_result() {
    docopts.parse $'Usage: p [-a]\n\nOptions:\n  -a  A\n  -b  B\n'
    assert_eq 0 "$?"
    assert_ok 'map.has DOCOPT -a'
    assert_fails 'map.has DOCOPT -b'
}

test_options_shortcut_excludes_usage_only_options() {
    _u=$'Usage:\n  p [options] <x>\n  p -t <y>\n\nOptions:\n  -q  Quiet\n'
    docopts.parse "$_u" -t a
    assert_eq 0 "$?"
    dv -t;    assert_eq true "$DV" "-t is a flag"
    dv '<y>'; assert_eq a "$DV" "<y>"
    assert_rc 64 'docopts.parse "$_u" -t'
}

test_wrapped_option_description() {
    _u=$'Usage: p [options]\n\nOptions:\n  --speed=<kn>  Speed in knots,\n                wrapped [default: 5].\n  --quiet       Quiet.\n'
    docopts.parse "$_u" --quiet
    assert_eq 0 "$?"
    dv --quiet; assert_eq true "$DV" "--quiet after a wrapped description"
    dv --speed; assert_eq 5 "$DV" "default on the continuation line"
}

test_options_on_the_section_line_and_several_sections() {
    _u=$'Usage: p [options]\n\nOptions: -a  A.\n\nAdvanced options:\n  -b  B.\n'
    docopts.parse "$_u" -ab
    assert_eq 0 "$?"
    dv -a; assert_eq true "$DV" "-a"
    dv -b; assert_eq true "$DV" "-b"
}

test_long_option_prefix() {
    _u=$'Usage: p [--verbose] [--version-check]\n'
    docopts.parse "$_u" --verb
    assert_eq 0 "$?"
    dv --verbose; assert_eq true "$DV" "--verb is --verbose"
    assert_rc 64 'docopts.parse "$_u" --ver'
    assert_contains "$ERR" "not a unique prefix"
}

test_repeated_command_counts() {
    docopts.parse 'Usage: p go...' go go go
    assert_eq 0 "$?"
    dt go; assert_eq int "$DT"; dv go; assert_eq 3 "$DV"
}

test_repeated_option_default_is_split() {
    docopts.parse $'Usage: p [--dir=<d>]...\n\nOptions:\n  --dir=<d>  Dirs [default: a b]\n'
    dv '--dir,#'; assert_eq 2 "$DV" "count"
    dv '--dir,1'; assert_eq b "$DV" "second"
}

test_either_keeps_the_branch_that_consumes_most() {
    docopts.parse $'Usage: p (<a> | <a> <b>)\n' 1 2
    assert_eq 0 "$?"
    dv '<b>'; assert_eq 2 "$DV" "<b>"
}

test_usage_errors_in_the_doc() {
    assert_rc 64 "docopts.parse \$'Usage: p\\nusage: q' x"
    assert_contains "$ERR" "More than one"
    assert_rc 64 "docopts.parse 'Usage: p [a'"
    assert_contains "$ERR" "unmatched"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    # 10 to 19 ms in every shell (no process is run, so sh is no slower)
    assert_perf 100000 5 'docopts.parse "$USAGE_NAVAL" ship new Guardian Titanic' 'parse naval ship new'
}
