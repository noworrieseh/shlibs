# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shlibs.plugin
# import: shlibs.profile

# The profiling plugin (lib/shlibs/profile).  A test enables it first and imports what it measures after,
# because only modules imported after a plugin exists are wrapped.  time.sleep is the function with a known
# duration: it cannot return early, so a measurement has a lower bound.  Times are microseconds.

setup() { :; }

# The harness loads time.sleep itself (proc.wait), so its alias exists and is not wrapped; drop it, and the
# import makes it again, with the plugin enabled
__t_fresh() {
    local __tf_n
    for __tf_n in "$@"; do
        unalias "$__tf_n" 2>/dev/null
        shlibs.import "$__tf_n"
    done
}

# a measured number is at least LOW and below a limit far above any slow host's delay
__t_between() {
    [ "$1" -ge "$2" ] && [ "$1" -lt "$(($2 + 3000000))" ]
}

test_enable_creates_the_plugin_and_disable_removes_it() {
    assert_rc 0 'shlibs.profile.enable'
    shlibs.plugin.read profile handler r
    assert_eq __shlibs_profile_handler "$r"
    assert_rc 0 'shlibs.profile.disable'
    assert_rc 1 'shlibs.plugin.read profile handler'
    assert_rc 1 'shlibs.profile.disable'
}

test_enable_twice_keeps_one_plugin() {
    shlibs.profile.enable
    assert_rc 0 'shlibs.profile.enable time.sleep'
    shlibs.plugin.list r
    assert_eq profile "$r"
}

test_enable_after_disable_works_again() {
    shlibs.profile.enable
    shlibs.profile.disable
    assert_rc 0 'shlibs.profile.enable'
    shlibs.plugin.read profile enabled r
    assert_eq 1 "$r"
}

test_enable_refuses_a_bad_name() {
    assert_rc 2 'shlibs.profile.enable "a b"'
    assert_rc 2 'shlibs.profile.enable str.up-per'
    assert_rc 1 'shlibs.plugin.read profile handler'
}

test_one_function_is_timed() {
    shlibs.profile.enable time.sleep
    __t_fresh time.sleep
    eval 'time.sleep 0.2'
    shlibs.profile.get time.sleep calls r
    assert_eq 1 "$r"
    shlibs.profile.get time.sleep total r
    assert_ok '__t_between "$r" 200000'
    shlibs.profile.get time.sleep min m
    shlibs.profile.get time.sleep max x
    shlibs.profile.get time.sleep avg a
    assert_eq "$r" "$m"
    assert_eq "$r" "$x"
    assert_eq "$r" "$a"
}

test_a_name_and_its_function_are_the_same_entry() {
    shlibs.profile.enable time.sleep
    __t_fresh time.sleep
    eval 'time.sleep 0.05'
    shlibs.profile.get time.sleep total a
    shlibs.profile.get __time_sleep total b
    assert_eq "$a" "$b"
}

test_calls_add_up_and_min_max_are_kept() {
    shlibs.profile.enable time.sleep
    __t_fresh time.sleep
    eval 'time.sleep 0.3'
    eval 'time.sleep 0.1'
    eval 'time.sleep 0.2'
    shlibs.profile.get time.sleep calls c
    shlibs.profile.get time.sleep total t
    shlibs.profile.get time.sleep min mn
    shlibs.profile.get time.sleep max mx
    shlibs.profile.get time.sleep avg av
    assert_eq 3 "$c"
    assert_ok '__t_between "$t" 600000'
    assert_ok '__t_between "$mn" 100000'
    assert_ok '__t_between "$mx" 300000'
    assert_ok '[ "$mn" -lt "$mx" ]'
    assert_eq "$((t / 3))" "$av"
}

# two library functions measured in one run, each with its own numbers
test_several_functions_are_timed_in_one_run() {
    shlibs.profile.enable time.sleep str.upper
    __t_fresh time.sleep; shlibs.import str.upper
    eval 'time.sleep 0.1'
    eval 'str.upper abc r'
    eval 'time.sleep 0.2'
    eval 'str.upper def r'
    eval 'str.upper ghi r'
    shlibs.profile.get time.sleep calls c
    assert_eq 2 "$c"
    shlibs.profile.get str.upper calls c
    assert_eq 3 "$c"
    shlibs.profile.get time.sleep total t
    assert_ok '__t_between "$t" 300000'
    shlibs.profile.get str.upper total u
    assert_ok '[ "$u" -ge 0 ] && [ "$u" -lt "$t" ]'
}

# calls that overlap in time: a measured function that calls another measured function, and the callee's
# own callee.  Each keeps its own start, so the outer interval holds the inner ones
test_overlapping_calls_are_each_timed() {
    shlibs.profile.enable __t_outer __t_inner time.sleep
    __t_fresh time.sleep
    eval '__t_inner() { time.sleep 0.2; }'
    eval '__t_outer() { time.sleep 0.1; __shlibs_api_call __t_inner; }'
    __shlibs_api_call __t_outer
    shlibs.profile.get __t_outer total o
    shlibs.profile.get __t_inner total i
    shlibs.profile.get time.sleep total s
    shlibs.profile.get time.sleep calls c
    assert_eq 2 "$c"
    assert_ok '__t_between "$i" 200000'
    assert_ok '__t_between "$s" 300000'
    # outer = its own 0.1 s sleep + the whole of inner
    assert_ok '[ "$o" -ge "$((i + 100000))" ]'
    assert_ok '[ "$o" -ge "$s" ]'
    assert_eq '' "$__shlibs_profile_stack"
}

test_a_function_that_calls_itself_is_timed_each_time() {
    shlibs.profile.enable __t_rec
    eval '__t_rec() { if [ "$1" -gt 0 ]; then __shlibs_api_call __t_rec "$(($1 - 1))"; fi; }'
    __shlibs_api_call __t_rec 3
    shlibs.profile.get __t_rec calls c
    assert_eq 4 "$c"
    shlibs.profile.get __t_rec max x
    shlibs.profile.get __t_rec min m
    assert_ok '[ "$m" -le "$x" ]'
    assert_eq '' "$__shlibs_profile_stack"
}

test_functions_that_are_not_listed_are_not_timed() {
    shlibs.profile.enable time.sleep
    __t_fresh time.sleep; shlibs.import str.upper
    eval 'str.upper abc r'
    assert_eq ABC "$r"
    assert_rc 1 'shlibs.profile.get str.upper calls'
    eval 'time.sleep 0.01'
    assert_rc 0 'shlibs.profile.get time.sleep calls'
}

test_with_no_names_every_wrapped_function_is_timed() {
    shlibs.profile.enable
    shlibs.import str.upper str.lower
    eval 'str.upper abc r'
    eval 'str.lower ABC r'
    assert_rc 0 'shlibs.profile.get str.upper calls'
    assert_rc 0 'shlibs.profile.get str.lower calls'
}

test_the_result_of_the_function_is_unchanged() {
    shlibs.profile.enable str.upper
    shlibs.import str.upper
    eval 'str.upper abc r'
    assert_eq ABC "$r"
    run 'shlibs.profile.get str.upper calls'
    assert_eq 1 "$OUTL"
}

test_report_lists_each_function() {
    shlibs.profile.enable time.sleep str.upper
    __t_fresh time.sleep; shlibs.import str.upper
    eval 'str.upper abc r'
    eval 'time.sleep 0.05'
    shlibs.profile.report r
    case $r in
        'FUNCTION CALLS TOTAL_US MIN_US MAX_US AVG_US'*) ;;
        *) fail "no header: $r" ;;
    esac
    assert_contains "$r" '__str_upper 1 '
    assert_contains "$r" '__time_sleep 1 '
    # in the order of the first call
    case $r in
        *__str_upper*__time_sleep*) ;;
        *) fail "order: $r" ;;
    esac
    run 'shlibs.profile.report'
    assert_eq "$r" "$OUTL"
}

test_reset_forgets_the_numbers() {
    shlibs.profile.enable str.upper
    shlibs.import str.upper
    eval 'str.upper abc r'
    assert_rc 0 'shlibs.profile.reset'
    assert_rc 1 'shlibs.profile.get str.upper calls'
    assert_no_vars __shlibs_profile___str_upper
    shlibs.profile.report r
    assert_eq 'FUNCTION CALLS TOTAL_US MIN_US MAX_US AVG_US' "$r"
    eval 'str.upper abc r'
    shlibs.profile.get str.upper calls c
    assert_eq 1 "$c"
}

test_disable_keeps_the_numbers() {
    shlibs.profile.enable str.upper
    shlibs.import str.upper
    eval 'str.upper abc r'
    shlibs.profile.disable
    shlibs.profile.get str.upper calls c
    assert_eq 1 "$c"
}

test_get_bad_arguments() {
    assert_rc 2 'shlibs.profile.get'
    assert_rc 2 'shlibs.profile.get str.upper'
    assert_rc 2 'shlibs.profile.get str.upper bogus'
    assert_rc 2 'shlibs.profile.get str.upper calls 1x'
    assert_rc 2 'shlibs.profile.get "a b" calls'
    assert_rc 1 'shlibs.profile.get str.upper calls'
    assert_rc 2 'shlibs.profile.report 1x'
}
