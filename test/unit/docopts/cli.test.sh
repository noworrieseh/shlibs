# import: docopts

# Runs lib/docopts/cmd as a command with the shell under test (TEST_SHELL_CMD) and
# evaluates the code it prints in that same shell.

P="$TEST_ROOT/lib/docopts/cmd"
CLI_USAGE='Usage: tool run [options] <cmd> [<args>...]

Options:
  -n, --dry-run  Dry
  -k <key>       Key [default: none]
'

# cli ARGS...: run p with the usage above; sets OUT, ERR, RC
cli() {
    run "\"\$TEST_SHELL_CMD\" \"\$P\" -h \"\$CLI_USAGE\" : $*"
}

test_prints_help_without_arguments() {
    run '"$TEST_SHELL_CMD" "$P"'
    assert_eq 0 "$RC"
    assert_contains "$OUT" "docopt.bash"
}

test_global_variables() {
    cli "run -k abc ls a 'b c'"
    assert_eq 0 "$RC"
    eval "$OUT"
    assert_eq abc "$k" "k"
    assert_eq ls "$cmd" "cmd"
    assert_eq true "$run" "run"
    assert_eq false "$dry_run" "dry_run"
    assert_eq 2 "${#args[@]}" "number of <args>"
    assert_eq "a|b c|" "$(printf '%s|' "${args[@]}")" "<args>"
}

test_option_default_is_used() {
    cli "run ls"
    eval "$OUT"
    assert_eq none "$k"
}

test_prefix_for_variable_names() {
    run '"$TEST_SHELL_CMD" "$P" -G opt -h "$CLI_USAGE" : run -n ls x'
    eval "$OUT"
    assert_eq ls "$opt_cmd" "opt_cmd"
    assert_eq true "$opt_dry_run" "opt_dry_run"
    assert_eq x "${opt_args[*]}" "opt_args"
}

test_associative_array_output() {
    skip_on "bash3 sh" "-A emits an associative array, which the consuming shell must support natively" && return 0
    run '"$TEST_SHELL_CMD" "$P" -A arr -h "$CLI_USAGE" : run -n ls "a b"'
    assert_eq 0 "$RC"
    eval "$OUT"
    key='<cmd>';      assert_eq ls "${arr[$key]}" "<cmd>"
    key='--dry-run';  assert_eq true "${arr[$key]}" "--dry-run"
    key='<args>,#';   assert_eq 1 "${arr[$key]}" "<args> count"
    key='<args>,0';   assert_eq "a b" "${arr[$key]}" "<args> first"
}

test_keys_are_not_mangled_with_no_mangle() {
    run '"$TEST_SHELL_CMD" "$P" --no-mangle -h "$CLI_USAGE" : run ls'
    assert_contains "$OUT" "<cmd>='ls'"
    assert_contains "$OUT" "--dry-run=false"
}

test_unknown_option_is_a_usage_error() {
    cli "run --bogus"
    assert_eq 64 "$RC"
    assert_contains "$ERR" "unknown option: --bogus"
}

test_version_text() {
    run '"$TEST_SHELL_CMD" "$P" -V 1.2.3 -h "$CLI_USAGE" : --version'
    assert_eq 0 "$RC"
    assert_contains "$OUT" "1.2.3"
}

test_the_parser_file_is_a_library_not_a_command() {
    run '"$TEST_SHELL_CMD" "$TEST_ROOT/lib/docopts/parse"'
    assert_eq 2 "$RC"
    assert_contains "$ERR" "library"
}

test_help_text_is_the_usage_block_of_cmd() {
    # The help is read from the comments at the top of cmd by docopts.read, not kept in its body.
    run '"$TEST_SHELL_CMD" "$P"'
    help=$OUTL
    run "docopts.read \"\$P\""
    assert_eq "$OUTL" "$help"
    assert_contains "$help" "Usage:"
    assert_contains "$help" "--no-mangle"
}

test_output_order_is_the_same_in_every_shell() {
    # plain keys in byte order, then the repeat counts
    run '"$TEST_SHELL_CMD" "$P" -A arr -h "$CLI_USAGE" : run -n ls a b'
    assert_eq 0 "$RC"
    _expect="declare -A arr
arr+=(['--dry-run']=true)
arr+=(['-k']='none')
arr+=(['<args>,0']='a')
arr+=(['<args>,1']='b')
arr+=(['<cmd>']='ls')
arr+=(['run']='true')
arr+=(['<args>,#']=2)"
    assert_eq "$_expect" "$OUTL"
}

# ---- performance ------------------------------------------------------------

# Starts a shell, loads shlibs and parses: process start-up dominates.
test_perf() {
    case $TEST_SHELL in
        sh) _budget=2500000 _n=1 ;;   # start-up plus one parse with the portable defaults: about 0.6 s on macOS
        *) _budget=250000 _n=2 ;;
    esac
    assert_perf "$_budget" "$_n" '"$TEST_SHELL_CMD" "$P" -h "$CLI_USAGE" : run -n ls' 'run as a command'
}
