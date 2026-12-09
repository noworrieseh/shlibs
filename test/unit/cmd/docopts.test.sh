# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: cmd.docopts
# import: docopt
# import: data.array
# import: data.map

# cmd.docopts, called as a function and evaluated in the shell under test, and run through a link named
# docopts to the shlibs script (the end of this file).

CLI_USAGE='Usage: tool run [options] <cmd> [<args>...]

Options:
  -n, --dry-run  Dry
  -k <key>       Key [default: none]
'

# cli ARGS...: run cmd.docopts with the usage above; sets OUT, ERR, RC
cli() {
    run "cmd.docopts -h \"\$CLI_USAGE\" : $*"
}

test_prints_help_without_arguments() {
    run 'cmd.docopts'
    assert_eq 0 "$RC"
    assert_contains "$OUT" "docopt.bash"
}

test_global_variables() {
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
    data.array.global args
    cli "run ls"
    eval "$OUT"
    assert_eq none "$k"
    data.array.length args n
    assert_eq 0 "$n" "empty <args>"
}

test_prefix_for_variable_names() {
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
    # The help is read from the comments at the top of the file by docopt.read, not kept in its body.
    run 'cmd.docopts'
    help=$OUTL
    run 'docopt.read -m cmd.docopts'
    assert_eq "$OUTL" "$help"
    assert_contains "$help" "Usage:"
    assert_contains "$help" "--no-mangle"
}

test_output_order_is_the_same_in_every_shell() {
    # plain keys in byte order, then the repeat counts
    run 'cmd.docopts -A arr -h "$CLI_USAGE" : run -n ls a b'
    assert_eq 0 "$RC"
    _expect="data.map.ismap arr || data.map.global arr
data.map.clear arr
data.map.set arr '--dry-run' true
data.map.set arr '-k' 'none'
data.map.set arr '<args>,0' 'a'
data.map.set arr '<args>,1' 'b'
data.map.set arr '<cmd>' 'ls'
data.map.set arr 'run' true
data.map.set arr '<args>,#' 2"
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
    assert_contains "$OUT" "docopt.bash"
    run 'cmd.docopts --version'
    assert_eq 0 "$RC"
    assert_contains "$OUT" "docopt.bash"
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
    run 'cmd.docopts --debug -h "$CLI_USAGE" : run ls'
    assert_eq 0 "$RC"
    assert_contains "$OUT" "docopt.bash debug: parsed arguments"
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
    assert_contains "$ERR" "invalid Bash identifier: '1x'"
    run 'cmd.docopts -G 1x -h "$CLI_USAGE" : run ls'
    assert_eq 1 "$RC"
    assert_contains "$ERR" "cannot transform"
}

# cmd.docopts emulates a command: a call leaves none of its variables, maps or arrays behind (the docopt
# settings it makes are its locals too, and so are the results of both its parses)
test_no_state_between_calls() {
    # the default results (DOCOPT, docopt.var) are the caller's: its parses use --var and leave them alone
    data.map.set DOCOPT sentinel kept
    cmd.docopts -A arr -h "$CLI_USAGE" : run -n ls a b >/dev/null; assert_eq 0 $?
    cmd.docopts -V 1.0 -h "$CLI_USAGE" : --version >/dev/null; assert_eq 0 $?
    cmd.docopts -h "$CLI_USAGE" : run ls >/dev/null; assert_eq 0 $?
    data.map.get DOCOPT sentinel _s; assert_eq kept "$_s" "DOCOPT is the caller's"
    for v in __cmd_docopts_argv __cmd_docopts_q __cmd_docopts_rc DOCOPT_HELP_REQUESTED DOCOPT_HELP_OUTPUT \
        DOCOPT_VERSION_REQUESTED DOCOPT_CLI_MODE DOCOPT_NO_HELP DOCOPT_VERSION DOCOPT_OPTIONS_FIRST; do
        eval "[ -z \"\${$v+x}\" ]" || fail "$v is still set"
    done
    for m in __cmd_docopts_opts __cmd_docopts_opts_TYPE __cmd_docopts_res __cmd_docopts_res_TYPE; do
        run "data.map.ismap $m"; assert_ne 0 "$RC" "$m is gone"
    done
    for a in __cmd_docopts_opts_NAMES __cmd_docopts_res_NAMES __cmd_docopts_vals __cmd_docopts_plain \
        __cmd_docopts_counts __cmd_docopts_keys; do
        run "data.array.isarray $a"; assert_ne 0 "$RC" "$a is gone"
    done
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
    assert_contains "$OUT" "data.array.fill args 'a b'"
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
    assert_perf 120000 5 'cmd.docopts -h "$CLI_USAGE" : run -n ls' 'cmd.docopts -h USAGE : run -n ls'
}

# A link starts a shell and loads shlibs: process start-up dominates.
test_perf_run_as_a_command() {
    ln -s "$TEST_ROOT/shlibs" "$TEST_DIR/docopts"
    # about 0.12 s; ksh93 about 0.3 s: it rewrites each file it reads (lib/shlibs/DESIGN.md, "ksh")
    case $TEST_SHELL in ksh) _budget=1250000 ;; *) _budget=250000 ;; esac
    assert_perf "$_budget" 2 '"$TEST_SHELL_CMD" "$TEST_DIR/docopts" -h "$CLI_USAGE" : run -n ls' 'run as a command'
}
