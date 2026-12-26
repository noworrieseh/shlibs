# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: cmd.touch
# import: time.epoch
# import: ext.fs.settimes
# import: ext.fs.atime
# import: ext.fs.mtime
# import: ext.fs.file_info

# _flavor: BSD or GNU touch, as cmd.touch takes it (the options differ)
_flavor() { __cmd_flavor; _fl=$__SHLIBS_CMD_FLAVOR; }
# _old FILE   the file at two known times in 2017
_old() { : > "$1"; ext.fs.settimes 1500000000 1500000100 "$1"; }
# _times FILE   _a and _m: the access and modification time
_times() { ext.fs.atime "$1" _a; ext.fs.mtime "$1" _m; }

test_creates_missing_files() {
    cmd.touch a 'b c'
    assert_file a
    assert_file 'b c'
    assert_eq 0 "$(wc -c < a | tr -d ' ')"
}

test_no_create() {
    cmd.touch -c nosuch
    assert_eq 0 $?
    assert_fails "[ -e nosuch ]"
}

test_an_existing_file_keeps_its_content_and_gets_the_current_time() {
    printf 'keep' > f
    ext.fs.settimes 1500000000 1500000100 f
    cmd.touch f; _rc=$?
    assert_eq 0 "$_rc"
    assert_eq keep "$(cat f)"
    _times f
    _d=$(( $(date +%s) - _m ))
    [ "$_d" -ge -5 ] && [ "$_d" -le 60 ] || fail "mtime is $_d s from now"
    _d=$(( $(date +%s) - _a ))
    [ "$_d" -ge -5 ] && [ "$_d" -le 60 ] || fail "atime is $_d s from now"
}

test_c_does_not_stop_an_existing_file_from_being_touched() {
    _old f
    cmd.touch -c f
    _times f
    [ "$_m" -gt 1600000000 ] || fail "-c left the mtime at $_m"
}

test_t_is_local_time() {
    : > f
    cmd.touch -t 202101011230.15 f; _rc=$?
    assert_eq 0 "$_rc"
    time.epoch 2021 1 1 12 30 15 _e
    _times f
    assert_eq "$_e" "$_m"; assert_eq "$_e" "$_a"
}

test_t_forms() {
    : > f
    cmd.touch -t 2101011230 f
    time.epoch 2021 1 1 12 30 0 _e
    _times f; assert_eq "$_e" "$_m"
    cmd.touch -t 6901011230 f
    time.epoch 1969 1 1 12 30 0 _e
    _times f; assert_eq "$_e" "$_m"
    cmd.touch -t 6801011230 f
    time.epoch 2068 1 1 12 30 0 _e
    _times f; assert_eq "$_e" "$_m"
    cmd.touch -t 202101011230 f
    time.epoch 2021 1 1 12 30 0 _e
    _times f; assert_eq "$_e" "$_m"
    cmd.touch -t 01011230 f; _rc=$?
    assert_eq 0 "$_rc"
}

test_a_and_m_choose_which_time_changes() {
    _old f
    cmd.touch -a -t 202101011230 f
    _times f
    time.epoch 2021 1 1 12 30 0 _e
    assert_eq "$_e" "$_a"; assert_eq 1500000100 "$_m"
    _old f
    cmd.touch -m -t 202101011230 f
    _times f
    assert_eq 1500000000 "$_a"; assert_eq "$_e" "$_m"
    _old f
    cmd.touch -am -t 202101011230 f
    _times f
    assert_eq "$_e" "$_a"; assert_eq "$_e" "$_m"
}

test_bundled_options_with_the_value_last_or_attached() {
    _old f
    cmd.touch -amt 202101011230 f
    time.epoch 2021 1 1 12 30 0 _e
    _times f; assert_eq "$_e" "$_m"
    _old f
    cmd.touch -t202101011230 f
    _times f; assert_eq "$_e" "$_m"
    cmd.touch -ct 202101011230 nosuch
    assert_fails "[ -e nosuch ]"
}

test_r_copies_both_times_to_the_nanosecond() {
    : > ref; : > f
    ext.fs.settimes 1600000000.25 1600000100.5 ref || return 0    # no tool here sets a fraction
    cmd.touch -r ref f; _rc=$?
    assert_eq 0 "$_rc"
    ext.fs.file_info f v; eval "set -- $v"
    assert_eq 1600000000 "$4"; assert_eq 1600000100 "$5"
    assert_eq 250000000 "${17}"; assert_eq 500000000 "${18}"
}

test_r_with_a_missing_file_is_status_1() {
    : > f
    run "cmd.touch -r nofile f"
    assert_eq 1 "$RC"
    assert_contains "$ERR" nofile
}

test_d_in_the_form_of_the_system() {
    _flavor
    : > f
    if [ "$_fl" = bsd ]; then
        cmd.touch -d 2021-06-15T12:00:00Z f; _rc=$?
    else
        cmd.touch -d '2021-06-15 12:00:00Z' f; _rc=$?
    fi
    assert_eq 0 "$_rc"
    _times f; assert_eq 1623758400 "$_m"
    if [ "$_fl" = bsd ]; then
        cmd.touch -d 2021-06-15T12:00:00.5Z f
    else
        cmd.touch -d '@1623758400.5' f
    fi
    ext.fs.file_info f v; eval "set -- $v"
    assert_eq 1623758400 "$5"
    [ "${18}" = 500000000 ] || [ "$_fl" = bsd ] || fail "fraction: ${18}"
}

test_d_gnu_forms_and_offsets() {
    _flavor
    [ "$_fl" = gnu ] || return 0
    : > f
    cmd.touch -d @1600000000 f; _times f; assert_eq 1600000000 "$_m"
    cmd.touch -d '2021-06-15 14:00:00 +0200' f; _times f; assert_eq 1623758400 "$_m"
    cmd.touch -d '2021-06-15T07:00:00-05:00' f; _times f; assert_eq 1623758400 "$_m"
    cmd.touch -d '2021-06-15 12:00' -m f
    run "cmd.touch -d 'next thursday' f"
    assert_eq 2 "$RC"
    assert_contains "$ERR" "not supported"
}

test_a_bad_time_is_status_1_and_touches_nothing() {
    _old f
    run "cmd.touch -t 2021010 f"
    assert_eq 1 "$RC"
    run "cmd.touch -t xyz f"
    assert_eq 1 "$RC"
    run "cmd.touch -A zz f"
    [ "$RC" -ne 0 ] || fail "bad option accepted"
    _times f
    assert_eq 1500000000 "$_a"; assert_eq 1500000100 "$_m"
}

test_adjust_on_bsd() {
    _flavor
    [ "$_fl" = bsd ] || return 0
    _old f
    cmd.touch -A 0100 f; _times f
    assert_eq 1500000060 "$_a"; assert_eq 1500000160 "$_m"
    cmd.touch -A -0030 -m f; _times f
    assert_eq 1500000060 "$_a"; assert_eq 1500000130 "$_m"
    cmd.touch -A 010000 -t 202101011230 f
    time.epoch 2021 1 1 13 30 0 _e
    _times f; assert_eq "$_e" "$_m"
    cmd.touch -A 0100 nosuch
    assert_fails "[ -e nosuch ]"
}

test_a_symbolic_link_itself() {
    : > f; ln -s f l
    ext.fs.settimes 1500000000 1500000000 f
    cmd.touch -h -t 202101011230 l; _rc=$?
    [ "$_rc" -ne 2 ] || return 0    # no tool here sets the time of a link
    assert_eq 0 "$_rc"
    _times f; assert_eq 1500000000 "$_m"
    cmd.touch -t 202101011230 l
    time.epoch 2021 1 1 12 30 0 _e
    _times f; assert_eq "$_e" "$_m"
}

test_options_after_the_first_operand() {
    _flavor
    : > f
    cmd.touch f -c
    if [ "$_fl" = bsd ]; then
        assert_file ./-c     # BSD stops reading options at the first operand
    else
        assert_fails "[ -e ./-c ]"
    fi
}

test_the_last_time_source_wins_on_bsd_and_gnu_refuses_two() {
    _flavor
    _old ref; : > f
    if [ "$_fl" = bsd ]; then
        cmd.touch -r ref -t 202101011230 f
        time.epoch 2021 1 1 12 30 0 _e
        _times f; assert_eq "$_e" "$_m"
        cmd.touch -t 202101011230 -r ref f
        _times f; assert_eq 1500000100 "$_m"
    else
        run "cmd.touch -r ref -t 202101011230 f"
        assert_eq 1 "$RC"
        assert_contains "$ERR" "more than one source"
    fi
}

test_usage_errors_are_status_1() {
    : > f
    run "cmd.touch"
    assert_eq 1 "$RC"
    run "cmd.touch -t"
    assert_eq 1 "$RC"
    run "cmd.touch -Q f"
    assert_eq 1 "$RC"
}

test_the_other_flavors_options_are_illegal() {
    _flavor
    : > f
    if [ "$_fl" = bsd ]; then
        run "cmd.touch --no-create f"; assert_eq 1 "$RC"
        run "cmd.touch -f f"; assert_eq 1 "$RC"
    else
        run "cmd.touch -A 0100 f"; assert_eq 1 "$RC"
    fi
}

test_a_failing_file_does_not_stop_the_others() {
    run "cmd.touch /nonexistent/dir/f ok"
    assert_eq 1 "$RC"
    assert_file ok
    assert_contains "$ERR" "/nonexistent/dir/f"
    run "cmd.touch '' ok2"
    assert_eq 1 "$RC"
    assert_file ok2
}

test_a_directory() {
    mkdir d
    ext.fs.settimes 1500000000 1500000000 d
    cmd.touch d; _rc=$?
    assert_eq 0 "$_rc"
    _times d; [ "$_m" -gt 1600000000 ] || fail "dir mtime $_m"
}

test_var_is_set_to_the_empty_string() {
    v=x
    cmd.touch --var v new
    assert_eq '' "$v"
    assert_file new
}

# ---- performance ------------------------------------------------------------

# creating a file runs no process, and a plain file operand needs no option parsing: both are the first path.  A counter
# rather than $RANDOM: dash has no RANDOM, and the same name on every call would make the later calls touch a file.
test_perf() {
    __t_touch_i=0
    assert_perf 1000 200 'cmd.touch "new$__t_touch_i"; __t_touch_i=$((__t_touch_i + 1))'
}

# an option sends the call through docopt, which parses the usage text on every call: no process, but 5 to 11 ms (bash 3.2:
# 25 ms, its portable maps are slower); a plain operand list never pays it.
test_perf_with_options() {
    case $TEST_SHELL in
        bash3) _budget=100000 ;;
        *) _budget=50000 ;;
    esac
    assert_perf "$_budget" 20 'cmd.touch -c nosuchfile'
}
