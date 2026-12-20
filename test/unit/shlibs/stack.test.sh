# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shlibs.plugin
# import: shlibs.stack

# The emulated call stack (lib/shlibs/stack).  By default it runs in dash only, so the tests that need it turn
# it on for the shell they run in ("$SHLIBS_SHELL"); each shows what a wrapped call puts on the stack.

setup() { T_LIST=; T_DEPTH=; T_F0=; T_F1=; T_AFTER=; }

# records what the stack is inside the call
__t_inner() {
    shlibs.stack.list T_LIST
    shlibs.stack.depth T_DEPTH
    shlibs.stack.get 0 T_F0
    shlibs.stack.get 1 T_F1
}
__t_outer() {
    __shlibs_api_call __t_inner
    shlibs.stack.list T_AFTER
}
__t_failing() { return 4; }
__t_rec() {
    if [ "$1" -gt 0 ]; then
        __shlibs_api_call __t_rec "$(($1 - 1))"
    else
        shlibs.stack.list T_LIST
        shlibs.stack.depth T_DEPTH
    fi
}
# an import made inside a wrapped function leaves that function's frame as it was
__t_imports() {
    shlibs.import str.lower
    shlibs.stack.list T_LIST
}

test_enable_is_for_dash_by_default() {
    assert_rc 0 'shlibs.stack.enable'
    shlibs.plugin.read stack shells r
    assert_eq dash "$r"
    case $SHLIBS_SHELL in
        dash) assert_eq 1 "$__shlibs_stack_on" ;;
        *) assert_eq '' "$__shlibs_stack_on" ;;
    esac
}

test_enable_for_named_shells() {
    shlibs.stack.enable "bash zsh dash ksh"
    assert_eq 1 "$__shlibs_stack_on"
}

test_enable_with_empty_shells_is_every_shell() {
    shlibs.stack.enable ''
    assert_eq 1 "$__shlibs_stack_on"
}

test_enable_for_another_shell_does_nothing_here() {
    shlibs.stack.enable nosuchshell
    assert_eq '' "$__shlibs_stack_on"
    __shlibs_api_call __t_inner
    assert_eq '' "$T_LIST"
}

test_enable_twice_keeps_one_plugin_and_takes_the_new_shells() {
    shlibs.stack.enable nosuchshell
    assert_rc 0 'shlibs.stack.enable "$SHLIBS_SHELL"'
    shlibs.plugin.list r
    assert_eq stack "$r"
    assert_eq 1 "$__shlibs_stack_on"
}

test_enable_bad_arguments() {
    assert_rc 2 'shlibs.stack.enable "a;b"'
    assert_rc 2 'shlibs.stack.enable dash extra'
    assert_rc 1 'shlibs.plugin.read stack handler'
}

test_a_call_is_on_the_stack_while_it_runs() {
    shlibs.stack.enable "$SHLIBS_SHELL"
    __shlibs_api_call __t_inner
    assert_eq __t_inner "$T_LIST"
    assert_eq 1 "$T_DEPTH"
    assert_eq __t_inner "$T_F0"
    assert_eq '' "$T_F1"
}

test_calls_nest_with_the_innermost_first() {
    shlibs.stack.enable "$SHLIBS_SHELL"
    __shlibs_api_call __t_outer
    assert_eq '__t_inner __t_outer' "$T_LIST"
    assert_eq 2 "$T_DEPTH"
    assert_eq __t_inner "$T_F0"
    assert_eq __t_outer "$T_F1"
    # back in the outer function the inner one is gone
    assert_eq __t_outer "$T_AFTER"
}

test_the_stack_is_empty_again_after_a_call() {
    shlibs.stack.enable "$SHLIBS_SHELL"
    __shlibs_api_call __t_outer
    shlibs.stack.depth d
    assert_eq 0 "$d"
    shlibs.stack.list l
    assert_eq '' "$l"
}

test_a_failing_call_is_popped_and_keeps_its_status() {
    shlibs.stack.enable "$SHLIBS_SHELL"
    assert_rc 4 '__shlibs_api_call __t_failing'
    shlibs.stack.depth d
    assert_eq 0 "$d"
}

test_a_function_that_calls_itself_has_a_frame_each_time() {
    shlibs.stack.enable "$SHLIBS_SHELL"
    __shlibs_api_call __t_rec 3
    assert_eq 4 "$T_DEPTH"
    assert_eq '__t_rec __t_rec __t_rec __t_rec' "$T_LIST"
    shlibs.stack.depth d
    assert_eq 0 "$d"
}

test_get_past_the_bottom_and_bad_arguments() {
    shlibs.stack.enable "$SHLIBS_SHELL"
    assert_rc 1 'shlibs.stack.get 0 r'
    assert_eq '' "$r"
    run 'shlibs.stack.get 0'
    assert_eq 1 "$RC"
    assert_empty "$OUT"
    assert_rc 2 'shlibs.stack.get'
    assert_rc 2 'shlibs.stack.get x'
    assert_rc 2 'shlibs.stack.get -1'
    assert_rc 2 'shlibs.stack.get 0 1x'
    assert_rc 2 'shlibs.stack.depth 1x'
    assert_rc 2 'shlibs.stack.list 1x'
}

test_list_and_depth_print_without_an_outvar() {
    shlibs.stack.enable "$SHLIBS_SHELL"
    run 'shlibs.stack.depth'
    assert_eq 0 "$OUTL"
    run 'shlibs.stack.list'
    assert_eq '' "$OUTL"
}

test_disable_removes_the_plugin_and_empties_the_stack() {
    shlibs.stack.enable "$SHLIBS_SHELL"
    assert_rc 0 'shlibs.stack.disable'
    assert_eq '' "$__shlibs_stack_on"
    assert_rc 1 'shlibs.plugin.read stack handler'
    assert_rc 1 'shlibs.stack.disable'
    __shlibs_api_call __t_inner
    assert_eq '' "$T_LIST"
}

test_an_alias_made_with_the_stack_on_is_on_the_stack() {
    shlibs.stack.enable "$SHLIBS_SHELL"
    shlibs.import str.upper
    eval '__t_upper() { str.upper abc r; shlibs.stack.list T_LIST; }'
    eval '__t_probe() { shlibs.stack.list T_LIST; }'
    # the call to str.upper has returned: only the function that made it is left running
    __shlibs_api_call __t_upper
    assert_eq __t_upper "$T_LIST"
}

test_an_import_leaves_the_stack_as_it_was() {
    shlibs.stack.enable "$SHLIBS_SHELL"
    shlibs.import str.upper
    shlibs.stack.depth d
    assert_eq 0 "$d"
    __shlibs_api_call __t_imports
    assert_eq __t_imports "$T_LIST"
    shlibs.stack.depth d
    assert_eq 0 "$d"
}

test_a_name_that_is_not_plain_is_a_question_mark() {
    shlibs.stack.enable "$SHLIBS_SHELL"
    __shlibs_stack_handler before 'a b'
    shlibs.stack.list l
    assert_eq '?' "$l"
    __shlibs_stack_handler after 'a b'
    shlibs.stack.depth d
    assert_eq 0 "$d"
}

test_frames_do_nothing_while_the_stack_is_off() {
    __shlibs_frame_push x
    assert_eq '' "$__shlibs_stack"
    __shlibs_frame_pop x
    assert_eq '' "$__shlibs_stack"
}

test_a_loader_frame_pops_only_its_own_name_and_keeps_the_status() {
    shlibs.stack.enable "$SHLIBS_SHELL"
    __shlibs_frame_push -
    __shlibs_frame_push __a
    __shlibs_frame_pop -
    shlibs.stack.list l
    assert_eq '__a -' "$l"
    __shlibs_frame_pop __a
    __shlibs_frame_pop -
    assert_eq '' "$__shlibs_stack"
    false
    __shlibs_frame_pop nothing
    assert_eq 1 "$?"
}
