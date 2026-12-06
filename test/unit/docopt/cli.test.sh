# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: docopt
# import: data.array

# Runs lib/docopt/cmd as a command with the shell under test (TEST_SHELL_CMD) and
# evaluates the code it prints in that same shell.

P="$TEST_ROOT/lib/docopt/cmd"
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
    run '"$TEST_SHELL_CMD" "$P" -G opt -h "$CLI_USAGE" : run -n ls x'
    eval "$OUT"
    assert_eq ls "$opt_cmd" "opt_cmd"
    assert_eq true "$opt_dry_run" "opt_dry_run"
    data.array.length opt_args n
    assert_eq 1 "$n" "number of opt_args"
    data.array.get opt_args 0 v; assert_eq x "$v" "opt_args,0"
}

test_associative_array_output() {
    run '"$TEST_SHELL_CMD" "$P" -A arr -h "$CLI_USAGE" : run -n ls "a b"'
    assert_eq 0 "$RC"
    eval "$OUT"
    data.map.get arr '<cmd>' v;      assert_eq ls "$v" "<cmd>"
    data.map.get arr '--dry-run' v;  assert_eq true "$v" "--dry-run"
    data.map.get arr '<args>,#' v;   assert_eq 1 "$v" "<args> count"
    data.map.get arr '<args>,0' v;   assert_eq "a b" "$v" "<args> first"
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
    run '"$TEST_SHELL_CMD" "$TEST_ROOT/lib/docopt/parse"'
    assert_eq 2 "$RC"
    assert_contains "$ERR" "library"
}

test_help_text_is_the_usage_block_of_cmd() {
    # The help is read from the comments at the top of cmd by docopt.read, not kept in its body.
    run '"$TEST_SHELL_CMD" "$P"'
    help=$OUTL
    run "docopt.read \"\$P\""
    assert_eq "$OUTL" "$help"
    assert_contains "$help" "Usage:"
    assert_contains "$help" "--no-mangle"
}

test_output_order_is_the_same_in_every_shell() {
    # plain keys in byte order, then the repeat counts
    run '"$TEST_SHELL_CMD" "$P" -A arr -h "$CLI_USAGE" : run -n ls a b'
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

# ---- performance ------------------------------------------------------------

# Starts a shell, loads shlibs and parses: process start-up dominates.
test_perf() {
    # 26 to 58 ms (sh starts the slowest)
    assert_perf 250000 2 '"$TEST_SHELL_CMD" "$P" -h "$CLI_USAGE" : run -n ls' 'run as a command'
}
