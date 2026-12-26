# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: cmd._helpers

t() { __cmd_takevar "$@"; r=$?; printf '%s|%s|%s' "$r" "$__cmd_var" "$__cmd_shift"; }

test_takevar() {
    assert_eq '0|v|2' "$(t --var v -l f)"
    assert_eq '0|v|1' "$(t --var=v -l f)"
    assert_eq '0||0' "$(t -l f)"
    assert_eq '2||2' "$(t --var 'bad name' f | sed 's/bad name//')"
    assert_eq '2||0' "$(t --var)"
}

test_binary_keeps_trailing_newlines() {
    __cmd_binary out printf 'a\n\n'
    assert_eq "$(printf 'a\n\nX')" "${out}X"
    __cmd_binary out sh -c 'exit 3'
    assert_eq 3 $?
}

# ---- performance ------------------------------------------------------------

# __cmd_lastopt: which of some options comes last, as docopt cannot say
test_lastopt_picks_the_last_of_the_choices() {
    __cmd_lastopt w rtd rtdA any -r x -t y f; assert_eq t "$w"
    __cmd_lastopt w rtd rtdA any -t y -r x f; assert_eq r "$w"
    __cmd_lastopt w rtd rtdA any -a f; assert_eq '' "$w"
    __cmd_lastopt w rtd rtdA any; assert_eq '' "$w"
}

test_lastopt_reads_bundles_and_attached_values() {
    __cmd_lastopt w rtd rtdA any -art x -d y f; assert_eq d "$w"
    __cmd_lastopt w rtd rtdA any -d y -act x f; assert_eq t "$w"
    __cmd_lastopt w rtd rtdA any -d y -r2021 f; assert_eq r "$w"
    __cmd_lastopt w rtd rtdA any -r x -ad y; assert_eq d "$w"
}

test_lastopt_does_not_read_a_value_as_options() {
    __cmd_lastopt w rtd rtdA any -d -r f; assert_eq d "$w"        # -r is the value of -d
    __cmd_lastopt w rtd rtdA any -A -t -r x; assert_eq r "$w"     # -t is the value of -A
    __cmd_lastopt w rtd rtdA any -t; assert_eq t "$w"            # a value that is not there
}

test_lastopt_stops_at_double_dash_and_skips_long_options() {
    __cmd_lastopt w rtd rtdA any -r x -- -t y; assert_eq r "$w"
    __cmd_lastopt w rtd rtdA any -r x --date=z; assert_eq r "$w"
}

test_lastopt_mode_first_stops_at_the_first_operand_and_any_does_not() {
    __cmd_lastopt w rtd rtdA first -r x f -t y; assert_eq r "$w"
    __cmd_lastopt w rtd rtdA any -r x f -t y; assert_eq t "$w"
    __cmd_lastopt w rtd rtdA any -r x - -t y; assert_eq t "$w"      # a lone - is an operand
}

test_lastopt_bad_outvar() {
    __cmd_lastopt 'a b' rtd rtdA any -r x; _rc=$?
    assert_eq 2 "$_rc"
}

test_perf() {
    assert_perf 100 500 '__cmd_takevar --var v -l f'
}
