# import: cmd.shlibs

# Runs the real command line tool with the shell under test.
test_list_shows_the_libraries() {
    run '"$TEST_SHELL_CMD" "$TEST_ROOT/shlibs" list'
    assert_eq 0 "$RC"
    assert_contains "$OUT" "Library: data"
    assert_contains "$OUT" "Library: fs"
}

test_unknown_command_is_a_usage_error() {
    run '"$TEST_SHELL_CMD" "$TEST_ROOT/shlibs" bogus-command'
    assert_ne 0 "$RC"
}

test_no_arguments_shows_the_usage() {
    run '"$TEST_SHELL_CMD" "$TEST_ROOT/shlibs"'
    assert_eq 0 "$RC"
    assert_contains "$OUT" "Usage:"
    assert_contains "$OUT" "shlibs list"
    assert_empty "$ERR" "nothing on stderr"
}

test_help_shows_the_usage() {
    run '"$TEST_SHELL_CMD" "$TEST_ROOT/shlibs" --help'
    assert_eq 0 "$RC"
    assert_contains "$OUT" "Usage:"
    assert_contains "$OUT" "shlibs list"
}

# ---- -c: run script code ------------------------------------------------------

test_c_runs_code() {
    run '"$TEST_SHELL_CMD" "$TEST_ROOT/shlibs" -c "echo hello"'
    assert_eq 0 "$RC"
    assert_eq hello "$(printf %s "$OUT")"
}

test_c_import_and_use_on_one_line() {
    run '"$TEST_SHELL_CMD" "$TEST_ROOT/shlibs" -c "shlibs.import sys; sys.os"'
    assert_eq 0 "$RC" "$ERR"
    assert_nonempty "$OUTL"
}

test_c_imports_the_modules_it_names() {
    run '"$TEST_SHELL_CMD" "$TEST_ROOT/shlibs" -c "data.map.global M; data.map.set M k v; data.map.get M k"'
    assert_eq 0 "$RC" "$ERR"
    assert_eq v "$(printf %s "$OUT")"
    run '"$TEST_SHELL_CMD" "$TEST_ROOT/shlibs" -c "version.atleast 4.3.2 5.0.0"'
    assert_eq 1 "$RC" "the status of the code"
}

test_c_leaves_lookalike_words_alone() {
    run '"$TEST_SHELL_CMD" "$TEST_ROOT/shlibs" -c "echo file.txt 1.2.3 nosuchlib.fn"'
    assert_eq 0 "$RC" "$ERR"
    assert_eq 'file.txt 1.2.3 nosuchlib.fn' "$(printf %s "$OUT")"
}

# ---- run through a link: the lib/cmd function of that name --------------------

# link NAME   a symbolic link NAME to the shlibs script in TEST_DIR
link() { ln -s "$TEST_ROOT/shlibs" "$TEST_DIR/$1"; }

test_a_link_named_after_a_cmd_function_runs_it() {
    link wc
    _f=$(fixture t "a b
c
")
    run '"$TEST_SHELL_CMD" "$TEST_DIR/wc" -l "$_f"'
    assert_eq 0 "$RC"
    assert_eq "$(LC_ALL=C wc -l "$_f")
" "$OUT" "the same output as wc"
    link cat
    run '"$TEST_SHELL_CMD" "$TEST_DIR/cat" "$_f" "$TEST_DIR/none"'
    assert_eq 1 "$RC" "the status of cmd.cat"
    assert_eq "a b
c
" "$OUT"
}

test_a_link_with_another_name_runs_the_command_line() {
    link foo
    run '"$TEST_SHELL_CMD" "$TEST_DIR/foo" list'
    assert_eq 0 "$RC"
    assert_contains "$OUT" "Library: cmd"
    link __init__
    run '"$TEST_SHELL_CMD" "$TEST_DIR/__init__" list'
    assert_contains "$OUT" "Library: cmd"
}

# ---- performance ------------------------------------------------------------

# Starts a shell and loads shlibs: process start-up dominates.
test_perf() {
    case $TEST_SHELL in
        sh) _budget=2500000 _n=1 ;;   # loads docopt with the portable defaults: about 0.6 s on macOS
        *) _budget=250000 _n=3 ;;
    esac
    assert_perf "$_budget" "$_n" '"$TEST_SHELL_CMD" "$TEST_ROOT/shlibs" list' 'shlibs list as a command'
}
