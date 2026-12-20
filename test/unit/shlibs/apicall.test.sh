# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shlibs.plugin

# __shlibs_api_call and __shlibs_api_wrap (lib/shlibs/import): the plugins run around a library call, and
# shlibs.import makes a wrapped alias only while a plugin is enabled.  Handlers write to T_LOG.

setup() { T_LOG=; }

__t_rec() { T_LOG="${T_LOG-}[$*]"; }
__t_a() { T_LOG="${T_LOG-}<a $1>"; }
__t_b() { T_LOG="${T_LOG-}<b $1>"; }
__t_count() { T_LOG="${T_LOG-}<$#>"; }
__t_fails() { return 3; }
__t_reent() { case $1 in before) eval 'str.upper hi __t_u'; T_LOG="${T_LOG-}(${__t_u})" ;; esac; }
__t_nested() { T_LOG="${T_LOG-}{nested}"; }
__t_outer() { __shlibs_api_call __t_nested; }
__t_status() { return "$1"; }

# does the alias NAME run through __shlibs_api_call?
__t_wrapped() {
    case $(alias "$1" 2>/dev/null) in
        *__shlibs_api_call*) return 0 ;;
    esac
    return 1
}

test_without_a_plugin_nothing_is_wrapped() {
    shlibs.import str.upper
    assert_fails '__t_wrapped str.upper'
    eval 'str.upper abc r'
    assert_eq ABC "$r"
}

test_a_plugin_wraps_modules_imported_after_it() {
    shlibs.plugin.create rec __t_rec
    shlibs.import str.upper
    assert_ok '__t_wrapped str.upper'
    eval 'str.upper abc r'
    assert_eq ABC "$r"
    assert_eq '[before __str_upper abc r][after __str_upper 0 abc r]' "$T_LOG"
}

test_a_module_imported_before_the_plugin_is_not_wrapped() {
    shlibs.import str.upper
    shlibs.plugin.create rec __t_rec
    eval 'str.upper abc r'
    assert_eq ABC "$r"
    assert_eq '' "$T_LOG"
}

test_plugins_run_in_creation_order_and_back() {
    shlibs.plugin.create a __t_a
    shlibs.plugin.create b __t_b
    __shlibs_api_call __t_nested
    assert_eq '<a before><b before>{nested}<b after><a after>' "$T_LOG"
}

test_the_status_of_the_call_is_kept_and_given_to_after() {
    shlibs.plugin.create rec __t_rec
    assert_rc 3 '__shlibs_api_call __t_status 3'
    assert_eq '[before __t_status 3][after __t_status 3 3]' "$T_LOG"
    assert_rc 0 '__shlibs_api_call __t_status 0'
}

test_the_status_of_a_handler_is_ignored() {
    shlibs.plugin.create bad __t_fails
    assert_rc 0 '__shlibs_api_call __t_nested'
    assert_eq '{nested}' "$T_LOG"
}

test_arguments_arrive_whole() {
    shlibs.plugin.create cnt __t_count
    __shlibs_api_call __t_nested 'a b' ''
    assert_eq '<4>{nested}<5>' "$T_LOG"
}

test_a_call_a_handler_makes_is_not_wrapped_again() {
    shlibs.plugin.create reent __t_reent
    shlibs.import str.upper
    assert_ok '__t_wrapped str.upper'
    eval 'str.upper abc r'
    assert_eq ABC "$r"
    assert_eq '(HI)' "$T_LOG"
}

test_wrapped_calls_nest() {
    shlibs.plugin.create rec __t_rec
    __shlibs_api_call __t_outer
    assert_eq '[before __t_outer][before __t_nested]{nested}[after __t_nested 0][after __t_outer 0]' "$T_LOG"
}

test_a_disabled_plugin_wraps_nothing() {
    shlibs.plugin.create rec __t_rec
    shlibs.plugin.update rec enabled 0
    shlibs.import str.upper
    assert_fails '__t_wrapped str.upper'
    shlibs.plugin.update rec enabled 1
    shlibs.import str.lower
    assert_ok '__t_wrapped str.lower'
}

test_a_plugin_for_another_shell_wraps_nothing() {
    shlibs.plugin.create other __t_rec nosuchshell
    shlibs.import str.upper
    assert_fails '__t_wrapped str.upper'
}

test_a_plugin_for_this_shell_wraps() {
    shlibs.plugin.create mine __t_rec "nosuchshell $SHLIBS_SHELL"
    shlibs.import str.upper
    assert_ok '__t_wrapped str.upper'
}

test_a_deleted_plugin_wraps_nothing_more() {
    shlibs.plugin.create rec __t_rec
    shlibs.plugin.delete rec
    shlibs.import str.upper
    assert_fails '__t_wrapped str.upper'
}

test_a_name_from_a_table_is_wrapped_too() {
    shlibs.plugin.create rec __t_rec
    shlibs.import m.i32.add
    assert_ok '__t_wrapped m.i32.add'
}

test_api_wrap_decides_by_name_and_target() {
    assert_fails '__shlibs_api_wrap str.foo __str_foo'
    shlibs.plugin.create rec __t_rec
    assert_ok '__shlibs_api_wrap str.foo __str_foo'
    assert_ok '__shlibs_api_wrap m.i32.add "__m_fix_arith add chk i32"'
    assert_fails '__shlibs_api_wrap shlibs.foo __shlibs_foo'
    assert_fails '__shlibs_api_wrap log.info __log_info'
    assert_fails '__shlibs_api_wrap str.foo "exec /bin/sh -c x"'
    assert_fails '__shlibs_api_wrap str.foo foo'
    assert_fails '__shlibs_api_wrap str.foo __'
    assert_fails '__shlibs_api_wrap str.foo "__str-foo"'
    assert_fails '__shlibs_api_wrap "" __str_foo'
}
