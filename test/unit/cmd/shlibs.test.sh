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

# --- where the library is: next to the script, not at a fixed path (see __shlibs_locate in shlibs) ---

# A copy of the script with a lib beside it, and a program that sources it and prints what it found.
# dash cannot tell where a sourced file is, so it is told with SHLIBS_SRC (bash and zsh ignore that).
__sl_setup() {
    mkdir -p inst lnk other
    cp "$TEST_ROOT/shlibs" inst/shlibs
    ln -sf "$TEST_ROOT/lib" inst/lib
    ln -sf "$PWD/inst/shlibs" lnk/curl
    ln -sf "$TEST_ROOT/lib" other/lib2
    printf '. "$1"\necho "$SHLIBS_LIB"\necho "$SHLIBS_SRC"\nsh -c '"'"'echo "$SHLIBS_SRC"'"'"'\n' > probe.sh
}

test_the_library_is_found_next_to_the_script() {
    __sl_setup
    run 'SHLIBS_SRC=$PWD/inst/shlibs SHLIBS_SOURCED=1 "$TEST_SHELL_CMD" probe.sh inst/shlibs'
    assert_eq 0 "$RC" "$ERR"
    _lib=$(printf '%s\n' "$OUT" | sed -n 1p)
    _src=$(printf '%s\n' "$OUT" | sed -n 2p)
    case $_lib in */inst/lib) ;; *) fail "SHLIBS_LIB is not next to the script: $_lib" ;; esac
    assert_ok '[ "$_src" -ef inst/shlibs ]'
}

# a link in a directory that has no lib: the script it points to is the one that counts
test_a_link_to_the_script_finds_the_library_next_to_the_script() {
    __sl_setup
    run 'SHLIBS_SRC=$PWD/lnk/curl SHLIBS_SOURCED=1 "$TEST_SHELL_CMD" probe.sh lnk/curl'
    assert_eq 0 "$RC" "$ERR"
    _lib=$(printf '%s\n' "$OUT" | sed -n 1p)
    case $_lib in */inst/lib) ;; *) fail "SHLIBS_LIB is not next to the script behind the link: $_lib" ;; esac
}

# a relative name works too: the child gets an absolute one
test_a_relative_path_to_the_script_is_made_absolute() {
    __sl_setup
    run 'SHLIBS_SRC=inst/shlibs SHLIBS_SOURCED=1 "$TEST_SHELL_CMD" probe.sh inst/shlibs'
    assert_eq 0 "$RC" "$ERR"
    _src=$(printf '%s\n' "$OUT" | sed -n 2p)
    case $_src in /*) ;; *) fail "SHLIBS_SRC is not absolute: $_src" ;; esac
}

test_a_library_set_by_the_caller_is_kept() {
    __sl_setup
    run 'SHLIBS_LIB=$PWD/other/lib2 SHLIBS_SRC=$PWD/inst/shlibs SHLIBS_SOURCED=1 "$TEST_SHELL_CMD" probe.sh inst/shlibs'
    assert_eq 0 "$RC" "$ERR"
    _lib=$(printf '%s\n' "$OUT" | sed -n 1p)
    assert_eq "$PWD/other/lib2" "$_lib"
}

# a child process can start shlibs again: it has the script's place from the environment
test_a_child_process_inherits_where_the_script_is() {
    __sl_setup
    run 'SHLIBS_SRC=$PWD/inst/shlibs SHLIBS_SOURCED=1 "$TEST_SHELL_CMD" probe.sh inst/shlibs'
    assert_eq 0 "$RC" "$ERR"
    _src=$(printf '%s\n' "$OUT" | sed -n 2p)
    _child=$(printf '%s\n' "$OUT" | sed -n 3p)
    assert_eq "$_src" "$_child"
}
