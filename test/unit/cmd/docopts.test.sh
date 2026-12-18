# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: cmd.docopts
# import: docopt
# import: data.array
# import: data.map
# import: str.trim

# cmd.docopts, called as a function and evaluated in the shell under test, and run through a link named
# docopts to the shlibs script (the end of this file).

CLI_USAGE='Usage: tool run [options] <cmd> [<args>...]

Options:
  -n, --dry-run  Dry
  -k <key>       Key [default: none]
'

# a counted option (-v), and an option with a value that is not given and has no default (-k)
COUNT_USAGE='Usage: tool [-v...] [options] <cmd>

Options:
  -k <key>  Key
  -v        Verbose
'

# names that sort differently as bytes and as variable names: mixed case, <a-b> against <a>, an empty list (<a>)
ORDER_USAGE='Usage: t [-a] [-B] [--Cc] [--b=<v>] [--z-y] <z> <a-b> FILE run [<l>...] [<a>...]

Options:
  -a  A
  -B  B
  --Cc  C
  --b=<v>  Bv
  --z-y  Z
'

# cli ARGS...: run cmd.docopts with the usage above; sets OUT, ERR, RC
cli() {
    run "cmd.docopts -h \"\$CLI_USAGE\" : $*"
}

test_prints_help_without_arguments() {
    run 'cmd.docopts'
    assert_eq 0 "$RC"
    assert_contains "$OUT" "docopts [options] -h <msg> : [<argv>...]"
}

test_global_variables() {
    skip_on dash "a list is a native array assignment; dash has the portable data.array emulation" && return 0
    data.array.global args
    cli "run -k abc ls a 'b c'"
    assert_eq 0 "$RC"
    eval "$OUT"
    assert_eq abc "$k" "k"
    assert_eq ls "$cmd" "cmd"
    assert_eq true "$run" "run"
    assert_eq false "$dry_run" "dry_run"
    data.array.length args n
    assert_eq 2 "$n" "number of <args>"
    data.array.get args 0 v; assert_eq a "$v" "<args>,0"
    data.array.get args 1 v; assert_eq 'b c' "$v" "<args>,1"
}

test_option_default_is_used() {
    skip_on dash "a list is a native array assignment; dash has the portable data.array emulation" && return 0
    skip_on ksh "in ksh93 NAME=() is a compound variable, not an empty array" && return 0
    data.array.global args
    cli "run ls"
    eval "$OUT"
    assert_eq none "$k"
    data.array.length args n
    assert_eq 0 "$n" "empty <args>"
}

test_prefix_for_variable_names() {
    skip_on dash "a list is a native array assignment; dash has the portable data.array emulation" && return 0
    data.array.global opt_args
    run 'cmd.docopts -G opt -h "$CLI_USAGE" : run -n ls x'
    eval "$OUT"
    assert_eq ls "$opt_cmd" "opt_cmd"
    assert_eq true "$opt_dry_run" "opt_dry_run"
    data.array.length opt_args n
    assert_eq 1 "$n" "number of opt_args"
    data.array.get opt_args 0 v; assert_eq x "$v" "opt_args,0"
}

test_associative_array_output() {
    skip_on "bash3 zsh dash ksh" "declare -A is bash 4+ (the docopts program prints bash; zsh keeps the quotes of a['key'] in the key)" && return 0
    run 'cmd.docopts -A arr -h "$CLI_USAGE" : run -n ls "a b"'
    assert_eq 0 "$RC"
    eval "$OUT"
    data.map.get arr '<cmd>' v;      assert_eq ls "$v" "<cmd>"
    data.map.get arr '--dry-run' v;  assert_eq true "$v" "--dry-run"
    data.map.get arr '<args>,#' v;   assert_eq 1 "$v" "<args> count"
    data.map.get arr '<args>,0' v;   assert_eq "a b" "$v" "<args> first"
}

test_keys_are_not_mangled_with_no_mangle() {
    run 'cmd.docopts --no-mangle -h "$CLI_USAGE" : run ls'
    assert_contains "$OUT" "<cmd>='ls'"
    assert_contains "$OUT" "--dry-run=false"
}

test_unknown_option_is_a_usage_error() {
    cli "run --bogus"
    assert_eq 64 "$RC"
    assert_contains "$ERR" "unknown option: --bogus"
}

test_version_text() {
    run 'cmd.docopts -V 1.2.3 -h "$CLI_USAGE" : --version'
    assert_eq 0 "$RC"
    assert_contains "$OUT" "1.2.3"
}

test_help_text_is_the_usage_block_of_the_file() {
    # The help is the docopts program's own: its first line, then the block read from the comments at the top
    # of the file by docopt.read, not kept in the body.
    run 'cmd.docopts --help'
    assert_eq 0 "$RC"
    help=$OUTL
    run 'docopt.read -m cmd.docopts'
    block=$OUTL
    assert_eq "Shell interface for docopt, the CLI description language.

$block" "$help"
    assert_contains "$help" "Usage:"
    assert_contains "$help" "--no-mangle"
}

# the first lines of the help of the docopts program, word for word
test_help_starts_as_the_docopts_program_does() {
    run 'cmd.docopts -h'
    assert_eq 0 "$RC"
    _expect="Shell interface for docopt, the CLI description language.

Usage:
  docopts [options] -h <msg> : [<argv>...]
  docopts [options] [--no-declare] -A <name>   -h <msg> : [<argv>...]
  docopts [options] -G <prefix>  -h <msg> : [<argv>...]
  docopts [options] --no-mangle  -h <msg> : [<argv>...]

Options:"
    case $OUT in
        "$_expect"*) ;;
        *) fail "the help does not start as the docopts program's does" ;;
    esac
}

test_output_order_is_the_same_in_every_shell() {
    # the keys in byte order, a list's elements and then its length where its name sorts, as the docopts
    # program prints them
    run 'cmd.docopts -A arr -h "$CLI_USAGE" : run -n ls a b'
    assert_eq 0 "$RC"
    _expect="declare -A arr
arr['--dry-run']=true
arr['-k']='none'
arr['<args>,0']='a'
arr['<args>,1']='b'
arr['<args>,#']=2
arr['<cmd>']='ls'
arr['run']=true"
    assert_eq "$_expect" "$OUTL"
}

test_help_without_a_message() {
    # docopt wants a value for -h, so cmd.docopts answers the one-word call itself (as the usage says)
    run 'cmd.docopts -h'
    assert_eq 0 "$RC"
    assert_contains "$OUT" "--no-mangle"
    run 'cmd.docopts --help'
    assert_eq 0 "$RC"
    assert_contains "$OUT" "--no-mangle"
}

test_version_without_a_message() {
    run 'cmd.docopts -V'
    assert_eq 0 "$RC"
    assert_contains "$OUT" "cmd.docopts shlibs"
    run 'cmd.docopts --version'
    assert_eq 0 "$RC"
    assert_contains "$OUT" "cmd.docopts shlibs"
}

test_help_message_from_stdin() {
    run 'printf "%s" "$CLI_USAGE" | cmd.docopts -h - : run -k abc ls'
    assert_eq 0 "$RC"
    assert_contains "$OUT" "k='abc'"
    assert_contains "$OUT" "cmd='ls'"
}

test_help_and_version_from_stdin_split_by_the_separator() {
    run 'printf "%s\n----\n%s" "$CLI_USAGE" "v9.8" | cmd.docopts -h - -V - : --version'
    assert_eq 0 "$RC"
    assert_contains "$OUT" "v9.8"
    # -s names another separator (not one that starts with =: zsh would look it up as a command)
    run 'printf "%s\n@@@@\n%s" "$CLI_USAGE" "v7" | cmd.docopts -h - -V - -s @@@@ : --version'
    assert_eq 0 "$RC"
    assert_contains "$OUT" "v7"
}

test_stdin_without_the_separator_is_a_usage_error() {
    run 'printf "%s" "$CLI_USAGE" | cmd.docopts -h - -V - : --version'
    assert_eq 64 "$RC"
    assert_contains "$ERR" "docopt: help and version separator not found on stdin"
    run 'printf "%s\n----\nv1\n----\nv2" "$CLI_USAGE" | cmd.docopts -h - -V - : --version'
    assert_eq 64 "$RC"
    assert_contains "$ERR" "docopt: too many help/version sections on stdin"
}

test_options_first_flag() {
    skip_on dash "a list is a native array assignment; dash has the portable data.array emulation" && return 0
    # -O: after the first positional every word is positional, even one that looks like an option
    data.array.global args
    run 'cmd.docopts -O -h "$CLI_USAGE" : run ls -n x'
    assert_eq 0 "$RC"
    eval "$OUT"
    assert_eq false "$dry_run" "dry_run"
    data.array.length args n
    assert_eq 2 "$n" "number of <args>"
    data.array.get args 0 v; assert_eq -n "$v" "<args>,0"
}

test_no_help_flag() {
    # without -H the arguments' --help prints the help; with it, --help is an unknown option
    run 'cmd.docopts -h "$CLI_USAGE" : run --help'
    assert_eq 0 "$RC"
    assert_contains "$OUT" "Usage: tool run"
    run 'cmd.docopts -H -h "$CLI_USAGE" : run --help'
    assert_eq 64 "$RC"
    assert_contains "$ERR" "unknown option: --help"
}

test_debug_flag() {
    # the docopts program's --debug layout: its options first, then the parsed arguments, then the code
    run 'cmd.docopts --debug -h "$CLI_USAGE" : run ls'
    assert_eq 0 "$RC"
    assert_contains "$OUT" "################## golang ##################"
    assert_contains "$OUT" "################## bash ##################"
    assert_contains "$OUT" "cmd='ls'"
}

test_arguments_after_the_colon_are_not_its_own_options() {
    # --debug is an option of cmd.docopts, but after the ':' it is one of the arguments to parse: the
    # usage above does not have it, so it is the arguments' unknown option, and nothing is printed
    run 'cmd.docopts -h "$CLI_USAGE" : run --debug'
    assert_eq 64 "$RC"
    assert_contains "$ERR" "unknown option: --debug"
    assert_eq "" "$OUT"
}

test_its_own_usage_errors_are_docopts() {
    # no Usage line has -A and -G together, or --no-declare without -A
    run 'cmd.docopts -A arr -G opt -h "$CLI_USAGE" : run ls'
    assert_eq 64 "$RC"
    assert_contains "$ERR" "docopt: arguments do not match"
    run 'cmd.docopts --no-declare -h "$CLI_USAGE" : run ls'
    assert_eq 64 "$RC"
    assert_contains "$ERR" "docopt: arguments do not match"
    # no ':' before the arguments
    run 'cmd.docopts -h "$CLI_USAGE" run ls'
    assert_eq 64 "$RC"
    assert_contains "$ERR" "docopt: arguments do not match"
    # an option it does not have
    run 'cmd.docopts --bogus -h "$CLI_USAGE" : run ls'
    assert_eq 64 "$RC"
    assert_contains "$ERR" "unknown option: --bogus"
    # -A needs its name
    run 'cmd.docopts -h "$CLI_USAGE" -A'
    assert_eq 64 "$RC"
    assert_contains "$ERR" "requires argument"
}

test_a_name_that_is_no_variable_is_refused() {
    run 'cmd.docopts -A 1x -h "$CLI_USAGE" : run ls'
    assert_eq 1 "$RC"
    assert_contains "$ERR" "-A: not a valid Bash identifier: '1x'"
    run 'cmd.docopts -G 1x -h "$CLI_USAGE" : run ls'
    assert_eq 1 "$RC"
    assert_contains "$ERR" "docopts:error: Print_bash_global:cannot transform into a bash identifier: '--dry-run' => '1x_dry_run'"
}

# -G keeps the dashes of - and --, as docopts does: prefix__ and prefix___
test_prefix_mangles_single_and_double_dash() {
    run 'cmd.docopts -G p -h "Usage: x [-] [--] <a>" : - -- q'
    assert_eq 0 "$RC"
    assert_eq "p__=true
p___=true
p_a='q'" "$OUTL"
}

# the newlines around the separator belong to neither the help text nor the version text
test_version_from_stdin_has_no_newline_around_it() {
    run 'printf "%s\n----\nv9.8\n" "Usage: x [--version]

Options:
  --version  v" | cmd.docopts -h - -V - : --version'
    assert_eq 0 "$RC"
    assert_eq "echo 'v9.8'
exit 0" "$OUTL"
}

# nothing is printed when a name is refused, so evaluating the output never runs a part of it
test_nothing_is_printed_when_names_collide() {
    run 'cmd.docopts -h "Usage: x [--foo-bar] [--foo_bar]" : --foo-bar'
    assert_eq 1 "$RC"
    assert_eq "" "$OUT"
    assert_contains "$ERR" "docopts:error: Print_bash_global:--foo-bar: two or more elements have identically mangled names"
}

# the key named is the first one that had the name (sorted as bytes: -x -y <y> x, so <y> is the first to repeat
# a name, y, which -y had), with a prefix too
test_a_collision_names_the_first_key_that_had_the_name() {
    run 'cmd.docopts -h "Usage: t [-x] [-y] <y> x" : y x'
    assert_eq 1 "$RC"
    assert_eq "" "$OUT"
    assert_contains "$ERR" "docopts:error: Print_bash_global:-y: two or more elements have identically mangled names"
    run 'cmd.docopts -G p -h "Usage: t [-x] <x>" : x'
    assert_eq 1 "$RC"
    assert_eq "" "$OUT"
    assert_contains "$ERR" "docopts:error: Print_bash_global:-x: two or more elements have identically mangled names"
    # no mangling, no collision
    run 'cmd.docopts --no-mangle -h "Usage: t [-x] <x>" : x'
    assert_eq 0 "$RC"
}

# cmd.docopts emulates a command: a call leaves none of its variables, maps or arrays behind (the docopt
# settings it makes are its locals too, and so are the results of both its parses)
test_no_state_between_calls() {
    # the default results (DOCOPT, docopt.var) are the caller's: its parses use --var and leave them alone
    data.map.set DOCOPT sentinel kept
    cmd.docopts -A arr -h "$CLI_USAGE" : run -n ls a b >/dev/null; assert_eq 0 $?
    cmd.docopts -V 1.0 -h "$CLI_USAGE" : --version >/dev/null; assert_eq 0 $?
    cmd.docopts -h "$CLI_USAGE" : run ls >/dev/null; assert_eq 0 $?
    # a call that fails leaves nothing either
    cmd.docopts -A arr -G opt -h "$CLI_USAGE" : run ls 2>/dev/null; assert_eq 64 $?
    cmd.docopts -A 1x -h "$CLI_USAGE" : run ls 2>/dev/null; assert_eq 1 $?
    cmd.docopts -h "$CLI_USAGE" : run --bogus 2>/dev/null; assert_eq 64 $?
    data.map.get DOCOPT sentinel _s; assert_eq kept "$_s" "DOCOPT is the caller's"
    for v in __cmd_docopts_argv __cmd_docopts_q __cmd_docopts_rc DOCOPT_HELP_REQUESTED DOCOPT_HELP_OUTPUT \
        DOCOPT_VERSION_REQUESTED DOCOPT_CLI_MODE DOCOPT_NO_HELP DOCOPT_VERSION DOCOPT_OPTIONS_FIRST; do
        eval "[ -z \"\${$v+x}\" ]" || fail "$v is still set"
    done
    for m in __cmd_docopts_opts __cmd_docopts_opts_TYPE __cmd_docopts_res __cmd_docopts_res_TYPE; do
        run "data.map.ismap $m"; assert_ne 0 "$RC" "$m is gone"
    done
    for a in __cmd_docopts_opts_NAMES __cmd_docopts_res_NAMES __cmd_docopts_vals __cmd_docopts_plain \
        __cmd_docopts_keys; do
        run "data.array.isarray $a"; assert_ne 0 "$RC" "$a is gone"
    done
}

# ---- what the docopts program does, which this command does the same -------------
# The expected text below is what the docopts program (v0.6.4) prints for the same arguments.  The code it
# prints for the results is the docopts program's too; a usage error differs on purpose: a message on standard
# error and status 64, not code that prints the message and exits.

test_debug_output_is_the_docopts_programs() {
    run 'cmd.docopts --debug -h "$CLI_USAGE" : run -n ls a b'
    assert_eq 0 "$RC"
    str.trim "$CLI_USAGE" _doc
    _sp=' '
    _expect="################## golang ##################
             --debug : true
              --help : $CLI_USAGE
        --no-declare : false
           --no-help : false
         --no-mangle : false
     --options-first : false
         --separator : ----
           --version : <nil>
                  -A : <nil>
                  -G : <nil>
                   : : true
              <argv> : [run -n ls a b]
                 doc : $_doc
        bash_version :$_sp
################## bash ##################
           --dry-run : true
                  -k : none
              <args> : [a b]
               <cmd> : ls
                 run : true
----------------------------------------"
    case $OUT in
        "$_expect"*) ;;
        *) fail "--debug does not print what the docopts program prints" ;;
    esac
}

# the doc row has no white space around the text (the --help row is as given)
test_debug_shows_the_doc_without_white_space_around_it() {
    run 'cmd.docopts --debug -h "
Usage: t <a>

" : x'
    assert_eq 0 "$RC"
    assert_contains "$OUT" "                 doc : Usage: t <a>
        bash_version :"
}

test_counted_options_and_options_without_a_value() {
    run 'cmd.docopts -h "$COUNT_USAGE" : -v -v ls'
    assert_eq 0 "$RC"
    assert_eq "k=
v=2
cmd='ls'" "$OUTL"
}

test_counted_options_and_options_without_a_value_in_an_associative_array() {
    skip_on "bash3 zsh dash ksh" "declare -A is bash 4+ (the docopts program prints bash; zsh keeps the quotes of a['key'] in the key)" && return 0
    run 'cmd.docopts -A m -h "$COUNT_USAGE" : -v -v ls'
    assert_eq 0 "$RC"
    eval "$OUT"
    data.map.get m -k _v; assert_eq "" "$_v" "-k"
    data.map.get m -v _v; assert_eq 2 "$_v" "-v"
}

# -A without declaring the map: no 'ismap' and no 'clear' line
test_no_declare_with_the_associative_array() {
    run 'cmd.docopts -A a --no-declare -h "$CLI_USAGE" : run ls'
    assert_eq 0 "$RC"
    assert_eq "a['--dry-run']=false
a['-k']='none'
a['<args>,#']=0
a['<cmd>']='ls'
a['run']=true" "$OUTL"
}

# a quote, an empty word, a newline, a $ and a * in the values, in both outputs, and the output can be
# evaluated twice
test_values_are_safe_to_eval() {
    skip_on dash "a list is a native array assignment; dash has the portable data.array emulation" && return 0
    _o=$(cmd.docopts -h 'Usage: t <a>...' : "it's" '' 'x
y' '$HOME' '*')
    assert_eq 0 $?
    eval "$_o"
    eval "$_o"
    data.array.length a n; assert_eq 5 "$n" "number of <a>"
    data.array.get a 0 v; assert_eq "it's" "$v" "a,0"
    data.array.get a 1 v; assert_eq '' "$v" "a,1"
    data.array.get a 2 v; assert_eq 'x
y' "$v" "a,2"
    data.array.get a 3 v; assert_eq '$HOME' "$v" "a,3"
    data.array.get a 4 v; assert_eq '*' "$v" "a,4"
}

# the same values, in an associative array
test_values_are_safe_to_eval_in_an_associative_array() {
    skip_on "bash3 zsh dash ksh" "declare -A is bash 4+ (the docopts program prints bash; zsh keeps the quotes of a['key'] in the key)" && return 0
    _o=$(cmd.docopts -A m -h 'Usage: t <a>...' : "it's" '' 'x
y')
    assert_eq 0 $?
    eval "$_o"
    eval "$_o"
    data.map.get m '<a>,#' n; assert_eq 3 "$n" "<a> count"
    data.map.get m '<a>,0' v; assert_eq "it's" "$v" "<a>,0"
    data.map.get m '<a>,1' v; assert_eq '' "$v" "<a>,1"
    data.map.get m '<a>,2' v; assert_eq 'x
y' "$v" "<a>,2"
}

test_options_may_be_abbreviated_and_take_an_equals_sign() {
    run 'cmd.docopts --no-m -h "$CLI_USAGE" : run ls'
    assert_eq 0 "$RC"
    assert_contains "$OUT" "<cmd>='ls'"
    run 'cmd.docopts --opt -h "$CLI_USAGE" : run ls -n'
    assert_eq 0 "$RC"
    assert_contains "$OUT" "args=('-n')"
    run 'cmd.docopts --help="$CLI_USAGE" : run ls'
    assert_eq 0 "$RC"
    assert_contains "$OUT" "cmd='ls'"
    run 'cmd.docopts --version=1.2.3 -h "$CLI_USAGE" : --version'
    assert_eq 0 "$RC"
    assert_contains "$OUT" "1.2.3"
}

test_version_from_stdin_with_the_help_as_an_argument() {
    run 'printf v5 | cmd.docopts -h "$CLI_USAGE" -V - : --version'
    assert_eq 0 "$RC"
    assert_eq "echo 'v5'
exit 0" "$OUTL"
}

test_separator_with_an_equals_sign() {
    run 'printf "%s\n@@@@\n%s" "$CLI_USAGE" "v7" | cmd.docopts -h - -V - --separator=@@@@ : --version'
    assert_eq 0 "$RC"
    assert_contains "$OUT" "v7"
}

# - has no name of its own: it needs -G (-- is left out without it)
test_dash_without_a_prefix_is_refused() {
    run 'cmd.docopts -h "Usage: t [-] <a>" : - q'
    assert_eq 1 "$RC"
    assert_contains "$ERR" "docopts:error: Print_bash_global:Mangling not supported for: '-'"
    assert_eq "" "$OUT"
}

test_a_mismatch_of_the_arguments_is_a_usage_error() {
    cli ""
    assert_eq 64 "$RC"
    assert_contains "$ERR" "docopt: arguments do not match"
}

# docopts' rule is that an option given twice is an error, whatever docopt.repeat the caller has; and the
# results are not the caller's docopt.var
test_the_callers_docopt_settings_do_not_change_its_rules() {
    run 'SHLIBS_CFG_docopt_repeat=last; cmd.docopts -h "$CLI_USAGE" : run -k a -k b ls'
    assert_eq 64 "$RC"
    assert_contains "$ERR" "docopt: arguments do not match"
    run 'SHLIBS_CFG_docopt_repeat=last; cmd.docopts -A m -A n -h "$CLI_USAGE" : run ls'
    assert_eq 64 "$RC"
    run 'SHLIBS_CFG_docopt_var=MYRES; cmd.docopts -h "$CLI_USAGE" : run ls >/dev/null; data.map.ismap MYRES'
    assert_ne 0 "$RC"
}

# the order of the keys is the docopts program's: by name in byte order (an uppercase letter before a lowercase
# one, <a-b> before <a>), a list's elements and then its length where its name sorts, an empty list too
test_keys_are_in_the_order_of_the_docopts_program() {
    _sp=' '
    run 'cmd.docopts -A m -h "$ORDER_USAGE" : z1 ab f run l1 l2 a1 a2'
    assert_eq 0 "$RC"
    assert_eq "declare -A m
m['--Cc']=false
m['--b']=
m['--z-y']=false
m['-B']=false
m['-a']=false
m['<a-b>']='ab'
m['<a>,#']=0
m['<l>,0']='l1'
m['<l>,1']='l2'
m['<l>,2']='a1'
m['<l>,3']='a2'
m['<l>,#']=4
m['<z>']='z1'
m['FILE']='f'
m['run']=true" "$OUTL"
    # with --no-mangle the lists are in the same places
    run 'cmd.docopts --no-mangle -h "$ORDER_USAGE" : z1 ab f run l1 l2 a1 a2'
    assert_eq 0 "$RC"
    assert_eq "--Cc=false
--b=
--z-y=false
-B=false
-a=false
<a-b>='ab'
<a>=()
<l>=('l1' 'l2' 'a1' 'a2')
<z>='z1'
FILE='f'
run=true" "$OUTL"
}

# the variables are in the order of the keys, not of their names: a list is where its key sorts
test_variables_are_in_the_order_of_the_keys() {
    cli "run -k abc ls a 'b c'"
    assert_eq 0 "$RC"
    assert_eq "dry_run=false
k='abc'
args=('a' 'b c')
cmd='ls'
run=true" "$OUTL"
}

# ---- run through a link: the lib/cmd function of that name --------------------

# A link named docopts to the shlibs script runs cmd.docopts with the arguments (lib/cmd/DESIGN.md); the
# status is the function's.
test_a_link_named_docopts_runs_it() {
    ln -s "$TEST_ROOT/shlibs" "$TEST_DIR/docopts"
    run '"$TEST_SHELL_CMD" "$TEST_DIR/docopts" -h "$CLI_USAGE" : run -k abc ls "a b"'
    assert_eq 0 "$RC"
    assert_contains "$OUT" "k='abc'"
    assert_contains "$OUT" "cmd='ls'"
    assert_contains "$OUT" "args=('a b')"
    run '"$TEST_SHELL_CMD" "$TEST_DIR/docopts" -h "$CLI_USAGE" : run --bogus'
    assert_eq 64 "$RC"
    assert_contains "$ERR" "unknown option: --bogus"
    # no arguments: its own help, not the shlibs tool's
    run '"$TEST_SHELL_CMD" "$TEST_DIR/docopts"'
    assert_eq 0 "$RC"
    assert_contains "$OUT" "--no-mangle"
}

# ---- performance ------------------------------------------------------------

test_perf() {
    assert_perf 200000 5 'cmd.docopts -h "$CLI_USAGE" : run -n ls' 'cmd.docopts -h USAGE : run -n ls'
}

# A link starts a shell and loads shlibs: process start-up dominates.
test_perf_run_as_a_command() {
    ln -s "$TEST_ROOT/shlibs" "$TEST_DIR/docopts"
    # about 0.12 s; ksh93 about 0.3 s: it rewrites each file it reads (lib/shlibs/DESIGN.md, "ksh")
    case $TEST_SHELL in ksh) _budget=1250000 ;; *) _budget=400000 ;; esac
    assert_perf "$_budget" 2 '"$TEST_SHELL_CMD" "$TEST_DIR/docopts" -h "$CLI_USAGE" : run -n ls' 'run as a command'
}
