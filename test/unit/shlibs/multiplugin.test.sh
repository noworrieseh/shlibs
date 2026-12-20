# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shlibs.plugin
# import: shlibs.stack
# import: shlibs.profile
# import: shlibs.trace

# Several plugins enabled at once (lib/shlibs/import, __shlibs_api_call): the real stack, profile and trace
# plugins on the same calls, and small recorders where the order has to be seen.  The stack is turned on for
# the shell the test runs in ("$SHLIBS_SHELL"), as it is for dash only by default.

setup() {
    NL=$(printf '\n.')
    NL=${NL%.}
    T_LOG=$TEST_DIR/trace.log
    T_LIST=; T_IN=; T_OUT=; T_REC=; T_N=; T_U=
    shlibs.trace.output "$T_LOG"
}

__t_read() { cat "$T_LOG" 2>/dev/null; }

# the three real plugins on the functions named, created in this order: stack, profile, trace
__t_all() {
    shlibs.stack.enable "$SHLIBS_SHELL"
    shlibs.profile.enable "$@"
    shlibs.trace.enable "$@"
}

# does the alias NAME run through __shlibs_api_call?
__t_wrapped() {
    case $(alias "$1" 2>/dev/null) in
        *__shlibs_api_call*) return 0 ;;
    esac
    return 1
}

__t_probe() { shlibs.stack.list T_LIST; }
__t_inner() { shlibs.stack.list T_IN; }
__t_outer() { shlibs.stack.list T_OUT; __shlibs_api_call __t_inner; }
__t_status() { return "$1"; }
__t_args() { T_N=$#; return 5; }

# recorders: what they see, in the order they run
__t_a() { T_REC="${T_REC-}<a $1>"; }
__t_b() { T_REC="${T_REC-}<b $1>"; }
__t_c() { T_REC="${T_REC-}<c $1>"; }
__t_d() { T_REC="${T_REC-}<d $1>"; }
__t_bad() { return 9; }
# a handler that calls a wrapped function
__t_reent() { case $1 in before) eval 'str.upper hi T_U' ;; esac; }

test_three_plugins_see_one_call() {
    __t_all __t_probe
    __shlibs_api_call __t_probe a
    # the stack: the call is on it while it runs
    assert_eq __t_probe "$T_LIST"
    # the profiler: one call measured
    shlibs.profile.get __t_probe calls c
    assert_eq 1 "$c"
    # the trace: the call and its return
    assert_eq "[trace] -> __t_probe a${NL}[trace] <- __t_probe rc=0" "$(__t_read)"
    # and nothing is left behind
    shlibs.stack.depth d
    assert_eq 0 "$d"
    assert_eq 0 "$__shlibs_trace_depth"
    assert_eq '' "$__shlibs_profile_stack"
}

test_a_real_alias_runs_under_three_plugins() {
    __t_all str.upper
    shlibs.import str.upper
    assert_ok '__t_wrapped str.upper'
    eval 'str.upper abc r'
    assert_eq ABC "$r"
    shlibs.profile.get str.upper calls c
    assert_eq 1 "$c"
    assert_eq "[trace] -> __str_upper abc r${NL}[trace] <- __str_upper rc=0" "$(__t_read)"
    shlibs.stack.depth d
    assert_eq 0 "$d"
}

test_before_runs_in_creation_order_and_after_in_reverse_for_four() {
    shlibs.plugin.create a __t_a
    shlibs.plugin.create b __t_b
    shlibs.plugin.create c __t_c
    shlibs.plugin.create d __t_d
    __shlibs_api_call __t_probe
    assert_eq '<a before><b before><c before><d before><d after><c after><b after><a after>' "$T_REC"
}

test_nested_calls_with_all_three() {
    __t_all __t_outer __t_inner
    __shlibs_api_call __t_outer
    assert_eq __t_outer "$T_OUT"
    assert_eq '__t_inner __t_outer' "$T_IN"
    want="[trace] -> __t_outer${NL}[trace]   -> __t_inner${NL}[trace]   <- __t_inner rc=0${NL}[trace] <- __t_outer rc=0"
    assert_eq "$want" "$(__t_read)"
    shlibs.profile.get __t_outer calls co
    shlibs.profile.get __t_inner calls ci
    assert_eq 1 "$co"
    assert_eq 1 "$ci"
    # the outer interval holds the inner one
    shlibs.profile.get __t_outer total o
    shlibs.profile.get __t_inner total i
    assert_ok '[ "$o" -ge "$i" ]'
    shlibs.stack.depth d
    assert_eq 0 "$d"
}

test_status_and_arguments_pass_through_every_plugin() {
    __t_all __t_args
    assert_rc 5 '__shlibs_api_call __t_args "a b" ""'
    __shlibs_api_call __t_args 'a b' ''
    assert_eq 2 "$T_N"
    assert_contains "$(__t_read)" "-> __t_args 'a b' ''"
    assert_contains "$(__t_read)" '<- __t_args rc=5'
}

test_many_calls_add_up_in_every_plugin() {
    __t_all __t_probe
    i=0
    while [ "$i" -lt 50 ]; do
        __shlibs_api_call __t_probe
        i=$((i + 1))
    done
    shlibs.profile.get __t_probe calls c
    assert_eq 50 "$c"
    n=$(__t_read | grep -c -- '-> __t_probe')
    assert_eq 50 "$n"
    n=$(__t_read | grep -c -- '<- __t_probe rc=0')
    assert_eq 50 "$n"
    shlibs.stack.depth d
    assert_eq 0 "$d"
}

# one plugin is taken away: the others go on
test_disabling_one_plugin_leaves_the_others_running() {
    __t_all __t_probe
    __shlibs_api_call __t_probe
    shlibs.profile.disable
    rm -f "$T_LOG"
    T_LIST=
    __shlibs_api_call __t_probe
    assert_eq __t_probe "$T_LIST"
    assert_contains "$(__t_read)" '-> __t_probe'
    # the profiler kept what it had and took no more
    shlibs.profile.get __t_probe calls c
    assert_eq 1 "$c"
    shlibs.stack.disable
    rm -f "$T_LOG"
    T_LIST=
    __shlibs_api_call __t_probe
    assert_eq '' "$T_LIST"
    assert_contains "$(__t_read)" '-> __t_probe'
    shlibs.trace.disable
    rm -f "$T_LOG"
    __shlibs_api_call __t_probe
    assert_eq '' "$(__t_read)"
}

test_a_plugin_turned_off_with_update_stops_alone() {
    __t_all __t_probe
    shlibs.plugin.update trace enabled 0
    __shlibs_api_call __t_probe
    assert_eq '' "$(__t_read)"
    assert_eq __t_probe "$T_LIST"
    shlibs.profile.get __t_probe calls c
    assert_eq 1 "$c"
    shlibs.plugin.update trace enabled 1
    __shlibs_api_call __t_probe
    assert_contains "$(__t_read)" '-> __t_probe'
    shlibs.profile.get __t_probe calls c
    assert_eq 2 "$c"
}

test_with_every_plugin_gone_a_call_runs_bare_and_imports_are_not_wrapped() {
    __t_all __t_status
    shlibs.stack.disable
    shlibs.profile.disable
    shlibs.trace.disable
    assert_eq '' "${__shlibs_plugin_before-}"
    assert_eq '' "${__shlibs_plugin_after-}"
    assert_rc 3 '__shlibs_api_call __t_status 3'
    assert_eq '' "$(__t_read)"
    shlibs.import str.lower
    assert_fails '__t_wrapped str.lower'
}

# a handler that calls a wrapped function: the call goes straight through, and the other plugins do not see it
test_a_call_from_a_handler_is_not_seen_by_the_other_plugins() {
    shlibs.profile.enable str.upper
    shlibs.trace.enable str.upper
    shlibs.plugin.create reent __t_reent
    shlibs.import str.upper
    eval 'str.upper abc r'
    assert_eq ABC "$r"
    assert_eq HI "$T_U"
    shlibs.profile.get str.upper calls c
    assert_eq 1 "$c"
    r=$(__t_read)
    assert_eq "[trace] -> __str_upper abc r${NL}[trace] <- __str_upper rc=0" "$r"
}

test_a_handler_that_fails_does_not_stop_the_others() {
    shlibs.stack.enable "$SHLIBS_SHELL"
    shlibs.profile.enable __t_status
    shlibs.plugin.create bad __t_bad
    shlibs.trace.enable __t_status
    assert_rc 4 '__shlibs_api_call __t_status 4'
    shlibs.profile.get __t_status calls c
    assert_eq 1 "$c"
    assert_contains "$(__t_read)" '<- __t_status rc=4'
    shlibs.stack.depth d
    assert_eq 0 "$d"
}

# plugins for different shells on the same call: only the ones for this shell run
test_a_plugin_for_another_shell_is_skipped_and_the_rest_run() {
    shlibs.stack.enable nosuchshell
    shlibs.profile.enable __t_probe
    shlibs.trace.enable __t_probe
    shlibs.plugin.create other __t_a nosuchshell
    __shlibs_api_call __t_probe
    assert_eq '' "$T_LIST"
    assert_eq '' "$T_REC"
    shlibs.profile.get __t_probe calls c
    assert_eq 1 "$c"
    assert_contains "$(__t_read)" '-> __t_probe'
}

test_a_plugin_for_this_shell_runs_beside_one_for_another() {
    shlibs.stack.enable "$SHLIBS_SHELL"
    shlibs.plugin.create other __t_a nosuchshell
    shlibs.plugin.create mine __t_b "nosuchshell $SHLIBS_SHELL"
    __shlibs_api_call __t_probe
    assert_eq __t_probe "$T_LIST"
    assert_eq '<b before><b after>' "$T_REC"
}

test_the_plugins_apply_to_one_alias_made_after_they_all_exist() {
    __t_all str.upper str.lower
    shlibs.import str.upper str.lower
    eval 'str.upper abc r'
    eval 'str.lower ABC r'
    shlibs.profile.get str.upper calls a
    shlibs.profile.get str.lower calls b
    assert_eq 1 "$a"
    assert_eq 1 "$b"
    n=$(__t_read | grep -c -- '^\[trace\] -> ')
    assert_eq 2 "$n"
}
