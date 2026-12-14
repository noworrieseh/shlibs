# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: docopt
# import: data.map
# import: data.array
# import: setting.get
# import: setting.set
. "$TEST_ROOT/test/unit/docopt/_usage.sh"

_NL='
'

test_command_with_repeated_argument() {
    docopt.parse "$USAGE_NAVAL" ship new Guardian Titanic
    assert_eq 0 "$?"
    dv ship;        assert_eq true "$DV" "ship"
    dv new;         assert_eq true "$DV" "new"
    dv '<name>,#';  assert_eq 2 "$DV" "<name> count"
    dv '<name>,0';  assert_eq Guardian "$DV" "<name> first"
    dv '<name>,1';  assert_eq Titanic "$DV" "<name> second"
    dv mine;        assert_eq false "$DV" "mine"
}

test_positionals_and_option_value() {
    docopt.parse "$USAGE_NAVAL" ship Boat move 10 20 --speed=7
    assert_eq 0 "$?"
    dv '<name>,0';  assert_eq Boat "$DV"
    dv '<x>';       assert_eq 10 "$DV" "<x>"
    dv '<y>';       assert_eq 20 "$DV" "<y>"
    dv --speed;     assert_eq 7 "$DV" "--speed"
    dv move;        assert_eq true "$DV" "move"
}

test_option_default_value() {
    docopt.parse "$USAGE_NAVAL" ship Boat move 10 20
    dv --speed;     assert_eq 10 "$DV"
}

test_alternative_group_and_flag() {
    docopt.parse "$USAGE_NAVAL" mine set 5 6 --drifting
    assert_eq 0 "$?"
    dv mine;        assert_eq true "$DV" "mine"
    dv set;         assert_eq true "$DV" "set"
    dv remove;      assert_eq false "$DV" "remove"
    dv --drifting;  assert_eq true "$DV" "--drifting"
    dv --moored;    assert_eq false "$DV" "--moored"
}

test_unknown_command_is_a_usage_error() {
    assert_rc 64 "docopt.parse \"\$USAGE_NAVAL\" mine zap 5 6"
}

test_unknown_option_is_a_usage_error() {
    assert_rc 64 "docopt.parse \"\$USAGE_NAVAL\" ship new A --bogus"
    assert_contains "$ERR" "bogus"
}

test_missing_argument_is_a_usage_error() {
    assert_rc 64 "docopt.parse \"\$USAGE_NAVAL\" ship Boat move 10"
}

test_no_usage_section_is_a_usage_error() {
    assert_rc 64 "docopt.parse 'just some text' a b"
}

test_short_option_cluster() {
    docopt.parse "Usage: tool [-abc] <file>${_NL}${_NL}Options:${_NL}  -a  A${_NL}  -b  B${_NL}  -c  C${_NL}" -ac x
    assert_eq 0 "$?"
    dv -a; assert_eq true "$DV" "-a"
    dv -b; assert_eq false "$DV" "-b"
    dv -c; assert_eq true "$DV" "-c"
}

test_option_with_separate_value() {
    docopt.parse "Usage: tool [-o FILE] <in>${_NL}${_NL}Options:${_NL}  -o FILE  Output [default: a.out]${_NL}" -o out.bin src.c
    dv -o;     assert_eq out.bin "$DV" "-o"
    dv '<in>'; assert_eq src.c "$DV" "<in>"
}

test_double_dash_ends_options() {
    # as in Python docopt, -- itself is an argument unless Usage has [--]
    docopt.parse "Usage: tool [-v] <file>...${_NL}${_NL}Options:${_NL}  -v  Verbose${_NL}" -- -x y
    assert_eq 0 "$?"
    dv '<file>,#'; assert_eq 3 "$DV" "count"
    dv '<file>,0'; assert_eq -- "$DV" "first"
    dv '<file>,1'; assert_eq -x "$DV" "second"
    dv -v;         assert_eq false "$DV" "-v"
}

test_state_does_not_leak_between_calls() {
    docopt.parse "$USAGE_NAVAL" ship new A B C
    docopt.parse "$USAGE_NAVAL" ship new X
    dv '<name>,#'; assert_eq 1 "$DV" "count"
    dv '<name>,0'; assert_eq X "$DV" "first"
    dv '<name>,1'; assert_eq "" "$DV" "stale second value"
}

test_help_prints_usage_and_exits() {
    run '( docopt.parse "$USAGE_NAVAL" --help )'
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
    docopt.parse "$USAGE_MISC" -b run x y
    assert_eq 0 "$?"
    dv -a; assert_eq false "$DV" "-a"
    dv -b; assert_eq true "$DV" "-b"
    dv -c; assert_eq false "$DV" "-c"
    dv run; assert_eq true "$DV" "run"
    dv '<files>,#'; assert_eq 2 "$DV" "<files> count"
    dv '<files>,1'; assert_eq y "$DV" "<files> second"
}

test_bundle_with_all_options_given() {
    docopt.parse "$USAGE_MISC" -abc run
    assert_eq 0 "$?"
    dv -a; assert_eq true "$DV" "-a"
    dv -c; assert_eq true "$DV" "-c"
    dv '<files>,#'; assert_eq 0 "$DV" "<files> count"
}

test_repeated_option_with_value() {
    docopt.parse "$USAGE_MISC" --level=1 --level 2 run
    assert_eq 0 "$?"
    dv '--level,#'; assert_eq 2 "$DV" "count"
    dv '--level,0'; assert_eq 1 "$DV" "first"
    dv '--level,1'; assert_eq 2 "$DV" "second"
}

test_repeated_flag_counts() {
    docopt.parse "$USAGE_MISC" -vvv count
    assert_eq 0 "$?"
    dv -v; assert_eq 3 "$DV" "-vvv"
    docopt.parse "$USAGE_MISC" -v -v count
    dv -v; assert_eq 2 "$DV" "-v -v"
    docopt.parse "$USAGE_MISC" count
    dv -v; assert_eq 0 "$DV" "none"
}

test_required_group_with_alternatives() {
    docopt.parse "$USAGE_MISC" stop --now N3
    assert_eq 0 "$?"
    dv stop;  assert_eq true "$DV" "stop"
    dv start; assert_eq false "$DV" "start"
    dv --now; assert_eq true "$DV" "--now"
    dv NAME;  assert_eq N3 "$DV" "NAME"
    docopt.parse "$USAGE_MISC" start N1
    dv start; assert_eq true "$DV" "start"
    dv NAME;  assert_eq N1 "$DV" "NAME"
}

test_option_outside_its_branch_is_a_usage_error() {
    assert_rc 64 'docopt.parse "$USAGE_MISC" start --now N'
}

test_mutually_exclusive_options_are_a_usage_error() {
    assert_rc 64 'docopt.parse "$USAGE_NAVAL" mine set 1 2 --moored --drifting'
}

test_options_shortcut_and_upper_case_arguments() {
    docopt.parse "$USAGE_MISC" opt --quiet B
    assert_eq 0 "$?"
    dv opt;     assert_eq true "$DV" "opt"
    dv --quiet; assert_eq true "$DV" "--quiet"
    dv A;       assert_eq B "$DV" "A gets the first positional"
    docopt.parse "$USAGE_MISC" opt -q C
    dv --quiet; assert_eq true "$DV" "-q is --quiet"
}

test_double_dash_in_pattern() {
    docopt.parse "$USAGE_MISC" go -- -x y
    assert_eq 0 "$?"
    dv --;          assert_eq true "$DV" "--"
    dv '<rest>,#';  assert_eq 2 "$DV" "<rest> count"
    dv '<rest>,0';  assert_eq -x "$DV" "<rest> first"
}

test_optional_group_with_nested_alternatives() {
    docopt.parse "$USAGE_MISC" go left fast
    assert_eq 0 "$?"
    dv left; assert_eq true "$DV" "left"
    dv fast; assert_eq true "$DV" "fast"
    dv '<rest>,#'; assert_eq 0 "$DV" "<rest> count"
}

test_bar_outside_a_group_separates_whole_patterns() {
    _u='Usage: prog alt a|b'
    docopt.parse "$_u" alt a
    assert_eq 0 "$?" "prog alt a"
    dv a; assert_eq true "$DV" "a"
    assert_rc 64 'docopt.parse "$_u" alt b'
    assert_rc 64 'docopt.parse "$_u" alt "a|b"'
    assert_rc 0 'docopt.parse "$_u" b'
}

test_argument_name_with_a_space() {
    docopt.parse "Usage: tool [--out=<file name>] <input file>${_NL}" --out o v
    assert_eq 0 "$?"
    dv '--out';        assert_eq o "$DV" "--out"
    dv '<input file>'; assert_eq v "$DV" "<input file>"
    data.array.get DOCOPT_NAMES 1 _n; assert_eq '<input file>' "$_n" "DOCOPT_NAMES keeps the space"
}

test_short_option_with_attached_value() {
    docopt.parse "Usage: tool [-o FILE] <in>${_NL}${_NL}Options:${_NL}  -o FILE  Output [default: a.out]${_NL}" -oout.bin src.c
    dv -o; assert_eq out.bin "$DV" "-o"
}

test_repeated_argument_before_another_argument() {
    # Python docopt does not backtrack: <src>... takes every argument and <dst> gets none
    assert_rc 64 "docopt.parse 'Usage: cp <src>... <dst>' a b c"
}

test_usage_only_flag_before_an_argument() {
    docopt.parse 'Usage: cp [-r] <src> <dst>' -r a b
    assert_eq 0 "$?"
    dv -r;      assert_eq true "$DV" "-r"
    dv '<src>'; assert_eq a "$DV" "<src>"
}

# ---- Python docopt semantics ------------------------------------------------

# dt KEY: DT = DOCOPT_TYPE[KEY]
dt() { data.map.get DOCOPT_TYPE "$1" DT; }

test_types_follow_python() {
    docopt.parse "Usage: p [-v...] [--name=<n>] [--level=<l>] go <x> [<y>...]${_NL}${_NL}Options:${_NL}  --level=<l>  L [default: 3]${_NL}" -vv go X
    assert_eq 0 "$?"
    dt -v;      assert_eq int "$DT" "-v type";      dv -v; assert_eq 2 "$DV" "-v count"
    dt --name;  assert_eq none "$DT" "--name type"; dv --name; assert_eq "" "$DV" "--name is None"
    dt --level; assert_eq str "$DT" "--level type"; dv --level; assert_eq 3 "$DV" "--level default"
    dt go;      assert_eq bool "$DT" "go type"
    dt '<x>';   assert_eq str "$DT" "<x> type"
    dt '<y>';   assert_eq list "$DT" "<y> type";    dv '<y>,#'; assert_eq 0 "$DV" "<y> empty"
}

test_only_usage_and_shortcut_options_are_in_the_result() {
    docopt.parse "Usage: p [-a]${_NL}${_NL}Options:${_NL}  -a  A${_NL}  -b  B${_NL}"
    assert_eq 0 "$?"
    assert_ok 'data.map.has DOCOPT -a'
    assert_fails 'data.map.has DOCOPT -b'
}

test_options_shortcut_excludes_usage_only_options() {
    _u="Usage:${_NL}  p [options] <x>${_NL}  p -t <y>${_NL}${_NL}Options:${_NL}  -q  Quiet${_NL}"
    docopt.parse "$_u" -t a
    assert_eq 0 "$?"
    dv -t;    assert_eq true "$DV" "-t is a flag"
    dv '<y>'; assert_eq a "$DV" "<y>"
    assert_rc 64 'docopt.parse "$_u" -t'
}

test_wrapped_option_description() {
    _u="Usage: p [options]${_NL}${_NL}Options:${_NL}  --speed=<kn>  Speed in knots,${_NL}                wrapped [default: 5].${_NL}  --quiet       Quiet.${_NL}"
    docopt.parse "$_u" --quiet
    assert_eq 0 "$?"
    dv --quiet; assert_eq true "$DV" "--quiet after a wrapped description"
    dv --speed; assert_eq 5 "$DV" "default on the continuation line"
}

test_options_on_the_section_line_and_several_sections() {
    _u="Usage: p [options]${_NL}${_NL}Options: -a  A.${_NL}${_NL}Advanced options:${_NL}  -b  B.${_NL}"
    docopt.parse "$_u" -ab
    assert_eq 0 "$?"
    dv -a; assert_eq true "$DV" "-a"
    dv -b; assert_eq true "$DV" "-b"
}

test_long_option_prefix() {
    _u="Usage: p [--verbose] [--version-check]${_NL}"
    docopt.parse "$_u" --verb
    assert_eq 0 "$?"
    dv --verbose; assert_eq true "$DV" "--verb is --verbose"
    assert_rc 64 'docopt.parse "$_u" --ver'
    assert_contains "$ERR" "not a unique prefix"
}

test_repeated_command_counts() {
    docopt.parse 'Usage: p go...' go go go
    assert_eq 0 "$?"
    dt go; assert_eq int "$DT"; dv go; assert_eq 3 "$DV"
}

test_repeated_option_default_is_split() {
    docopt.parse "Usage: p [--dir=<d>]...${_NL}${_NL}Options:${_NL}  --dir=<d>  Dirs [default: a b]${_NL}"
    dv '--dir,#'; assert_eq 2 "$DV" "count"
    dv '--dir,1'; assert_eq b "$DV" "second"
}

test_either_keeps_the_branch_that_consumes_most() {
    docopt.parse "Usage: p (<a> | <a> <b>)${_NL}" 1 2
    assert_eq 0 "$?"
    dv '<b>'; assert_eq 2 "$DV" "<b>"
}

test_usage_errors_in_the_doc() {
    _u="Usage: p${_NL}usage: q"
    assert_rc 64 'docopt.parse "$_u" x'
    assert_contains "$ERR" "More than one"
    assert_rc 64 "docopt.parse 'Usage: p [a'"
    assert_contains "$ERR" "unmatched"
}

# ---- docopt-ng rules ---------------------------------------------------------

test_negative_numbers_are_arguments() {
    docopt.parse 'Usage: p [-v] <n>' -v -2.5
    assert_eq 0 "$?"
    dv '<n>'; assert_eq -2.5 "$DV" "-2.5 is an argument"
    dv -v;    assert_eq true "$DV" "-v"
    docopt.parse 'Usage: p <n>' -1e3
    dv '<n>'; assert_eq -1e3 "$DV" "-1e3"
    assert_rc 64 "docopt.parse 'Usage: p <n>' -x1"
}

test_option_descriptions_anywhere() {
    # before the usage, without indentation, after a blank line, with no "options:" heading
    _u="My tool.${_NL}${_NL}-q  Quiet.${_NL}${_NL}Usage: p [options]${_NL}${_NL}  -a  A${_NL}${_NL}  -b  B${_NL}--long=<v>  Long [default: x]${_NL}"
    docopt.parse "$_u" -qab
    assert_eq 0 "$?"
    dv -q;     assert_eq true "$DV" "-q, described before the usage"
    dv -b;     assert_eq true "$DV" "-b, after a blank line"
    dv --long; assert_eq x "$DV" "--long, not indented"
}

test_description_wrapped_without_a_double_space() {
    # the spellings end at the end of the line, so "output file" is description
    docopt.parse "Usage: p [options]${_NL}${_NL}-o FILE${_NL}   output file [default: a.out]${_NL}"
    dv -o; assert_eq a.out "$DV" "-o default"
}

test_help_text_errors() {
    _u="Usage: p [options]${_NL}  options: -x${_NL}"
    assert_rc 64 'docopt.parse "$_u"'
    assert_contains "$ERR" '"options:"'
    _u="Usage: p${_NL}${_NL}Example usage: p${_NL}"
    assert_rc 64 'docopt.parse "$_u"'
    assert_contains "$ERR" "More than one"
    _u="Usage:${_NL}${_NL}p${_NL}"
    assert_rc 64 'docopt.parse "$_u"'
    assert_contains "$ERR" "empty"
}

test_option_described_twice_is_ambiguous() {
    _u="Usage: p [options]${_NL}${_NL}-a  A${_NL}-a  A again${_NL}"
    assert_rc 64 'docopt.parse "$_u" -a'
    assert_contains "$ERR" "ambiguously"
}

test_help_after_an_ambiguous_prefix() {
    # docopt-ng: an ambiguous prefix is an unknown option, so a later --help still prints help
    _u="Usage: p [--verbose] [--version-x]${_NL}"
    run '( docopt.parse "$_u" --ver --help )'
    assert_eq 0 "$RC"
    assert_contains "$OUT" "Usage: p"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    # 2 to 9 ms with the cached DOC in every shell (no process is run)
    assert_perf 50000 5 'docopt.parse "$USAGE_NAVAL" ship new Guardian Titanic' 'parse naval ship new'
}

# ---- --var VAR: results in VAR, VAR_TYPE and VAR_NAMES ------------------------

test_var_stores_results_in_the_named_maps() {
    data.array.global ARGS_NAMES
    docopt.parse "$USAGE_NAVAL" ship new Guardian
    docopt.parse --var ARGS "$USAGE_NAVAL" ship Boat move 10 20 --speed=7
    assert_eq 0 "$?"
    data.map.get ARGS '<x>' _v;         assert_eq 10 "$_v" "ARGS <x>"
    data.map.get ARGS --speed _v;       assert_eq 7 "$_v" "ARGS --speed"
    data.map.get ARGS '<name>,0' _v;    assert_eq Boat "$_v" "ARGS <name>"
    data.map.get ARGS_TYPE '<name>' _v; assert_eq list "$_v" "ARGS_TYPE <name>"
    data.array.length ARGS_NAMES _v;    assert_ok "[ $_v -gt 0 ]"
    dv '<name>,0'; assert_eq Guardian "$DV" "DOCOPT is left alone"
}

test_var_equals_form_and_options_first() {
    docopt.parse --var=OPTS 'Usage: p [-v] <x>' -v a
    assert_eq 0 "$?"
    data.map.get OPTS -v _v; assert_eq true "$_v" "--var=OPTS"
    local DOCOPT_OPTIONS_FIRST=1
    docopt.parse --var OPTS 'Usage: p [-v] <x> [<rest>...]' a -v
    assert_eq 0 "$?"
    data.map.get OPTS '<rest>,0' _v; assert_eq -v "$_v" "options first with --var"
}

test_var_bad_name() {
    assert_rc 2 "docopt.parse --var 'not a name' 'Usage: p' 2>/dev/null"
    assert_rc 2 "docopt.parse --var 2>/dev/null"
    _plain=x
    assert_rc 2 "docopt.parse --var _plain 'Usage: p' 2>/dev/null"
}

# ---- the docopt.var setting: the default name for parse, value and enabled ----

test_setting_changes_the_default_name() {
    docopt.parse "$USAGE_NAVAL" ship new Guardian
    setting.set docopt.var OPTS
    docopt.parse "$USAGE_NAVAL" ship Boat move 10 20
    _rc=$?
    data.map.get OPTS '<x>' _x
    docopt.value '<y>' _y
    docopt.enabled move; _en=$?
    docopt.parse --var DOCOPT "$USAGE_NAVAL" mine set 1 2
    setting.set docopt.var
    assert_eq 0 "$_rc"
    assert_eq 10 "$_x" "parse filled OPTS"
    assert_eq 20 "$_y" "docopt.value reads OPTS"
    assert_eq 0 "$_en" "docopt.enabled reads OPTS"
    data.map.get OPTS_TYPE '<x>' _t; assert_eq str "$_t" "OPTS_TYPE"
    dv mine; assert_eq true "$DV" "--var DOCOPT still wins over the setting"
}

_scoped_parse() {
    local SHLIBS_CFG_docopt_var=LOCALARGS
    docopt.parse 'Usage: p <x>' hi
}

test_local_setting_scopes_the_default_name() {
    docopt.parse 'Usage: p <x>' outer
    _scoped_parse
    data.map.get LOCALARGS '<x>' _x; assert_eq hi "$_x" "inside the function"
    dv '<x>'; assert_eq outer "$DV" "DOCOPT untouched"
    setting.get docopt.var _v; assert_eq DOCOPT "$_v" "the setting is back"
}

test_setting_with_a_bad_name() {
    setting.set docopt.var 'bad name'
    assert_rc 2 "docopt.parse 'Usage: p' 2>/dev/null"
    assert_rc 2 "docopt.value x"
    assert_rc 2 "docopt.enabled x"
    setting.set docopt.var
}

# ---- the docopt.repeat setting: error (docopt-ng) or last (curl) ----------------

_RU='Usage: c [options] [-H <h>]... [-v...] <url>

Options:
  -X, --request METHOD  method [default: GET]
  -o FILE               output
  -k, --insecure        no TLS check
  -H <h>                header'

test_repeat_error_is_the_default() {
    setting.get docopt.repeat _r; assert_eq error "$_r" "default"
    assert_rc 64 'docopt.parse "$_RU" -X GET -X POST u 2>/dev/null'
    assert_rc 64 'docopt.parse "Usage: prog [options] [-a]

Options: -a" -aa 2>/dev/null'
    assert_rc 64 'docopt.parse "Usage: prog [-a]" -a -a 2>/dev/null'
}

test_repeat_last_uses_the_last_one() {
    setting.set docopt.repeat last
    docopt.parse "$_RU" -X GET -o a -k -X POST -k -o b u; _rc1=$?
    dv --request; _x1=$DV; dv -o; _o1=$DV; dv --insecure; _k1=$DV
    docopt.parse "$_RU" -X GET --request PUT u; _rc2=$?
    dv --request; _x2=$DV
    docopt.parse "Usage: prog [-a]" -a -a; _rc3=$?
    docopt.parse "$_RU" u; _rc4=$?
    dv --request; _x4=$DV
    setting.set docopt.repeat
    assert_eq 0 "$_rc1"
    assert_eq POST "$_x1" "-X last value"
    assert_eq b "$_o1" "-o last value"
    assert_eq true "$_k1" "repeated flag is true"
    assert_eq 0 "$_rc2"
    assert_eq PUT "$_x2" "short and long spellings are one option"
    assert_eq 0 "$_rc3" "a repeated usage-only flag"
    assert_eq 0 "$_rc4"
    assert_eq GET "$_x4" "default when not given"
}

test_repeat_last_keeps_repeatable_options() {
    setting.set docopt.repeat last
    docopt.parse "$_RU" -H a:1 -v -X GET -H b:2 -vv -X POST u; _rc=$?
    dv '-H,#'; _n=$DV; dv '-H,0'; _h0=$DV; dv '-H,1'; _h1=$DV; dv -v; _v=$DV; dv --request; _x=$DV
    assert_rc 64 'docopt.parse "Usage: prog [-v | -vv | -vvv]" -vvvv 2>/dev/null'
    assert_rc 64 'docopt.parse "$_RU" -X GET 2>/dev/null'
    assert_rc 64 'docopt.parse "$_RU" --bogus u 2>/dev/null'
    setting.set docopt.repeat
    assert_eq 0 "$_rc"
    assert_eq 2 "$_n" "-H keeps both"; assert_eq a:1 "$_h0"; assert_eq b:2 "$_h1"
    assert_eq 3 "$_v" "-v count"
    assert_eq POST "$_x"
}

_repeat_scoped() {
    local SHLIBS_CFG_docopt_repeat=last
    docopt.parse 'Usage: prog [-a]' -a -a
}

test_repeat_local_and_bad_value() {
    assert_rc 0 '_repeat_scoped'
    assert_rc 64 'docopt.parse "Usage: prog [-a]" -a -a 2>/dev/null'
    setting.set docopt.repeat first
    assert_rc 2 'docopt.parse "Usage: prog" 2>/dev/null'
    setting.set docopt.repeat
}

# ---- the cache: the same DOC reuses the work that depends only on it -----------

test_cache_after_an_unknown_option() {
    _u='Usage: p [-a] <x>'
    docopt.parse "$_u" -a v; assert_eq 0 "$?"
    run 'docopt.parse "$_u" --bogus v'; assert_eq 64 "$RC"; assert_contains "$ERR" 'unknown option: --bogus'
    # the unknown option must not be known now (the cache was dropped and rebuilt)
    run 'docopt.parse "$_u" --bogus v'; assert_contains "$ERR" 'unknown option: --bogus' "second time"
    docopt.parse "$_u" w; assert_eq 0 "$?"
    dv '<x>'; assert_eq w "$DV"; dv -a; assert_eq false "$DV"
}

test_cache_with_alternating_docs() {
    _a='Usage: p [-v] <x>'
    _b="Usage: q [--level=<l>] go${_NL}${_NL}Options:${_NL}  --level=<l>  L [default: 3]${_NL}"
    docopt.parse "$_a" -v one; dv '<x>'; assert_eq one "$DV"
    docopt.parse "$_b" go;     dv --level; assert_eq 3 "$DV"; assert_fails 'data.map.has DOCOPT -v'
    docopt.parse "$_a" two;    dv '<x>'; assert_eq two "$DV"; dv -v; assert_eq false "$DV"
    assert_fails 'data.map.has DOCOPT --level'
    data.array.length DOCOPT_NAMES _n; assert_eq 2 "$_n" "names of the last doc only"
}

test_cache_after_a_malformed_doc() {
    docopt.parse 'Usage: p <x>' a
    assert_rc 64 "docopt.parse 'Usage: p (<x>' a 2>/dev/null"
    docopt.parse 'Usage: p <x>' b; assert_eq 0 "$?"
    dv '<x>'; assert_eq b "$DV"
}
