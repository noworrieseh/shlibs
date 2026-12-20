# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shlibs.plugin
# import: shlibs.trace
# import: shlibs.profile

# The trace plugin (lib/shlibs/trace): the calls of tracked functions, written to a file the tests read back.
# It uses neither lib/log nor SHLIBS_LOG.

setup() {
    NL=$(printf '\n.')
    NL=${NL%.}
    T_LOG=$TEST_DIR/trace.log
    shlibs.trace.output "$T_LOG"
}

__t_read() { cat "$T_LOG" 2>/dev/null; }

__t_f() { return 0; }
__t_status() { return "$1"; }
__t_inner() { :; }
__t_other() { :; }
__t_outer() {
    __shlibs_api_call __t_inner x
    __shlibs_api_call __t_other
}

test_enable_creates_the_plugin_and_disable_removes_it() {
    assert_rc 0 'shlibs.trace.enable __t_f'
    shlibs.plugin.read trace handler r
    assert_eq __shlibs_trace_handler "$r"
    assert_rc 0 'shlibs.trace.disable'
    assert_rc 1 'shlibs.plugin.read trace handler'
    assert_rc 1 'shlibs.trace.disable'
}

test_enable_refuses_a_bad_name() {
    assert_rc 2 'shlibs.trace.enable "a b"'
    assert_rc 2 'shlibs.trace.enable str.up-per'
    assert_rc 1 'shlibs.plugin.read trace handler'
}

test_a_call_is_logged_with_its_arguments_and_its_status() {
    shlibs.trace.enable __t_f
    __shlibs_api_call __t_f a 'b c' ''
    r=$(__t_read)
    assert_eq "[trace] -> __t_f a 'b c' ''${NL}[trace] <- __t_f rc=0" "$r"
}

test_the_status_is_shown_and_kept() {
    shlibs.trace.enable __t_status
    assert_rc 3 '__shlibs_api_call __t_status 3'
    r=$(__t_read)
    assert_eq "[trace] -> __t_status 3${NL}[trace] <- __t_status rc=3" "$r"
}

test_a_function_that_is_not_tracked_is_not_logged() {
    shlibs.trace.enable __t_f
    __shlibs_api_call __t_other
    assert_eq '' "$(__t_read)"
}

# several tracked functions at once, one inside another: each call is indented by the tracked calls it is in
test_nested_calls_are_indented() {
    shlibs.trace.enable __t_outer __t_inner __t_other
    __shlibs_api_call __t_outer
    r=$(__t_read)
    want="[trace] -> __t_outer${NL}[trace]   -> __t_inner x${NL}[trace]   <- __t_inner rc=0"
    want="$want${NL}[trace]   -> __t_other${NL}[trace]   <- __t_other rc=0${NL}[trace] <- __t_outer rc=0"
    assert_eq "$want" "$r"
    assert_eq 0 "$__shlibs_trace_depth"
}

# a function that is not tracked does not indent the ones inside it
test_an_untracked_caller_does_not_indent() {
    shlibs.trace.enable __t_inner
    __shlibs_api_call __t_outer
    r=$(__t_read)
    assert_eq "[trace] -> __t_inner x${NL}[trace] <- __t_inner rc=0" "$r"
}

test_with_no_names_everything_wrapped_is_traced() {
    shlibs.trace.enable
    __shlibs_api_call __t_inner
    __shlibs_api_call __t_other
    r=$(__t_read)
    assert_eq "[trace] -> __t_inner${NL}[trace] <- __t_inner rc=0${NL}[trace] -> __t_other${NL}[trace] <- __t_other rc=0" "$r"
    shlibs.trace.list l
    assert_eq '*' "$l"
}

test_track_and_untrack_change_the_list() {
    shlibs.trace.enable __t_f
    assert_rc 0 'shlibs.trace.track __t_other str.upper'
    shlibs.trace.list l
    assert_eq '__t_f __t_other __str_upper' "$l"
    assert_rc 0 'shlibs.trace.track __t_f'
    shlibs.trace.list l
    assert_eq '__t_f __t_other __str_upper' "$l"
    assert_rc 0 'shlibs.trace.untrack __t_f'
    shlibs.trace.list l
    assert_eq '__t_other __str_upper' "$l"
    __shlibs_api_call __t_f
    assert_eq '' "$(__t_read)"
    __shlibs_api_call __t_other
    assert_ne '' "$(__t_read)"
}

test_untrack_of_a_function_not_listed_is_status_1_and_takes_the_rest() {
    shlibs.trace.enable __t_f __t_other
    assert_rc 1 'shlibs.trace.untrack __t_inner __t_f'
    shlibs.trace.list l
    assert_eq __t_other "$l"
}

test_untrack_when_everything_is_traced_is_status_1() {
    shlibs.trace.enable
    assert_rc 1 'shlibs.trace.untrack __t_f'
}

test_track_enables_the_plugin() {
    assert_rc 0 'shlibs.trace.track __t_f'
    assert_rc 0 'shlibs.plugin.read trace enabled'
    __shlibs_api_call __t_f
    assert_ne '' "$(__t_read)"
}

test_track_and_untrack_bad_arguments() {
    assert_rc 2 'shlibs.trace.track'
    assert_rc 2 'shlibs.trace.track "a b"'
    assert_rc 2 'shlibs.trace.untrack'
    assert_rc 2 'shlibs.trace.untrack "a b"'
    assert_rc 2 'shlibs.trace.list 1x'
}

test_arguments_are_quoted_as_shell_words() {
    shlibs.trace.enable __t_f
    __shlibs_api_call __t_f plain a/b.c=d "it's" 'a"b' '$x' ''
    r=$(__t_read)
    case $r in
        "[trace] -> __t_f plain a/b.c=d 'it'\\''s' 'a\"b' '\$x' ''"*) ;;
        *) fail "quoting: $r" ;;
    esac
}

test_a_function_made_by_an_alias_is_traced() {
    shlibs.trace.enable str.upper
    shlibs.import str.upper
    eval 'str.upper abc r'
    assert_eq ABC "$r"
    r=$(__t_read)
    assert_eq "[trace] -> __str_upper abc r${NL}[trace] <- __str_upper rc=0" "$r"
}

test_the_default_output_is_stderr() {
    shlibs.trace.output ''
    shlibs.trace.enable __t_f
    run '__shlibs_api_call __t_f a'
    assert_empty "$OUT"
    assert_contains "$ERR" '[trace] -> __t_f a'
    assert_contains "$ERR" '[trace] <- __t_f rc=0'
}

test_it_does_not_depend_on_shlibs_log() {
    SHLIBS_LOG=off
    shlibs.trace.enable __t_f
    __shlibs_api_call __t_f
    assert_ne '' "$(__t_read)"
    run '__shlibs_api_call __t_f'
    assert_empty "$ERR"
}

test_output_appends_and_checks_its_argument() {
    shlibs.trace.enable __t_f
    __shlibs_api_call __t_f one
    __shlibs_api_call __t_f two
    r=$(__t_read)
    assert_contains "$r" '-> __t_f one'
    assert_contains "$r" '-> __t_f two'
    assert_rc 2 'shlibs.trace.output a b'
    assert_rc 2 'shlibs.trace.output "a${NL}b"'
}

test_disable_keeps_the_list_and_stops_the_lines() {
    shlibs.trace.enable __t_f
    shlibs.trace.disable
    __shlibs_api_call __t_f
    assert_eq '' "$(__t_read)"
    shlibs.trace.list l
    assert_eq __t_f "$l"
    assert_rc 0 'shlibs.trace.track __t_other'
    shlibs.trace.list l
    assert_eq '__t_f __t_other' "$l"
}

# trace and the profiler on the same call: each plugin sees it
test_trace_and_profile_together() {
    shlibs.trace.enable __t_f
    shlibs.profile.enable __t_f
    __shlibs_api_call __t_f x
    assert_contains "$(__t_read)" '-> __t_f x'
    shlibs.profile.get __t_f calls c
    assert_eq 1 "$c"
}
