# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: shlibs.plugin

__t_handler() { :; }
__t_other() { :; }

test_plugin_functions_exist() {
    assert_ok 'shlibs.hasmodule shlibs.plugin.create'
    assert_ok 'shlibs.hasmodule shlibs.plugin.read'
    assert_ok 'shlibs.hasmodule shlibs.plugin.update'
    assert_ok 'shlibs.hasmodule shlibs.plugin.delete'
    assert_ok 'shlibs.hasmodule shlibs.plugin.list'
}

test_create_and_read() {
    assert_rc 0 'shlibs.plugin.create prof __t_handler'
    shlibs.plugin.read prof handler r
    assert_eq __t_handler "$r"
    shlibs.plugin.read prof enabled r
    assert_eq 1 "$r"
    shlibs.plugin.read prof shells r
    assert_eq '' "$r"
}

test_create_with_shells() {
    shlibs.plugin.create stack __t_handler dash
    shlibs.plugin.read stack shells r
    assert_eq dash "$r"
}

test_create_twice_is_status_1() {
    shlibs.plugin.create prof __t_handler
    assert_rc 1 'shlibs.plugin.create prof __t_other'
    shlibs.plugin.read prof handler r
    assert_eq __t_handler "$r"
}

test_create_bad_arguments_are_status_2() {
    assert_rc 2 'shlibs.plugin.create'
    assert_rc 2 'shlibs.plugin.create onlyname'
    assert_rc 2 'shlibs.plugin.create 1bad __t_handler'
    assert_rc 2 'shlibs.plugin.create a-b __t_handler'
    assert_rc 2 'shlibs.plugin.create prof no_such_handler_fn'
    assert_rc 2 'shlibs.plugin.create prof "a b"'
    assert_rc 2 'shlibs.plugin.create prof __t_handler "da;sh"'
    assert_rc 2 'shlibs.plugin.create prof __t_handler dash extra'
    shlibs.plugin.list r
    assert_eq '' "$r"
}

test_list_is_in_creation_order() {
    shlibs.plugin.create b __t_handler
    shlibs.plugin.create a __t_handler
    shlibs.plugin.create c __t_handler
    shlibs.plugin.list r
    assert_eq 'b a c' "$r"
}

test_list_prints_without_outvar() {
    shlibs.plugin.create a __t_handler
    shlibs.plugin.create b __t_handler
    run 'shlibs.plugin.list'
    assert_eq "a b" "$OUTL"
    assert_rc 2 'shlibs.plugin.list 1x'
}

test_read_missing_and_bad() {
    assert_rc 1 'shlibs.plugin.read nope handler'
    shlibs.plugin.create prof __t_handler
    assert_rc 2 'shlibs.plugin.read prof bogus'
    assert_rc 2 'shlibs.plugin.read prof handler 1x'
    assert_rc 2 'shlibs.plugin.read'
}

test_update_fields() {
    shlibs.plugin.create prof __t_handler
    assert_rc 0 'shlibs.plugin.update prof handler __t_other'
    shlibs.plugin.read prof handler r
    assert_eq __t_other "$r"
    shlibs.plugin.update prof shells 'bash zsh'
    shlibs.plugin.read prof shells r
    assert_eq 'bash zsh' "$r"
    shlibs.plugin.update prof enabled 0
    shlibs.plugin.read prof enabled r
    assert_eq 0 "$r"
}

test_update_missing_and_bad() {
    assert_rc 1 'shlibs.plugin.update nope enabled 0'
    shlibs.plugin.create prof __t_handler
    assert_rc 2 'shlibs.plugin.update prof enabled 2'
    assert_rc 2 'shlibs.plugin.update prof handler no_such_handler_fn'
    assert_rc 2 'shlibs.plugin.update prof bogus x'
    assert_rc 2 'shlibs.plugin.update prof enabled'
    shlibs.plugin.read prof enabled r
    assert_eq 1 "$r"
}

test_delete() {
    shlibs.plugin.create a __t_handler
    shlibs.plugin.create b __t_handler
    shlibs.plugin.create c __t_handler
    assert_rc 0 'shlibs.plugin.delete b'
    shlibs.plugin.list r
    assert_eq 'a c' "$r"
    assert_rc 1 'shlibs.plugin.read b handler'
    shlibs.plugin.delete a
    shlibs.plugin.list r
    assert_eq c "$r"
    shlibs.plugin.delete c
    shlibs.plugin.list r
    assert_eq '' "$r"
}

test_delete_missing_and_bad() {
    assert_rc 1 'shlibs.plugin.delete nope'
    assert_rc 2 'shlibs.plugin.delete'
    assert_rc 2 'shlibs.plugin.delete 1x'
}

test_delete_frees_its_variables() {
    shlibs.plugin.create prof __t_handler
    shlibs.plugin.delete prof
    assert_no_vars __shlibs_plugin_prof_
}

test_a_deleted_name_can_be_created_again() {
    shlibs.plugin.create prof __t_handler
    shlibs.plugin.delete prof
    assert_rc 0 'shlibs.plugin.create prof __t_other'
    shlibs.plugin.read prof handler r
    assert_eq __t_other "$r"
}

test_a_name_inside_another_is_not_confused() {
    shlibs.plugin.create ab __t_handler
    shlibs.plugin.create a __t_other
    shlibs.plugin.delete a
    shlibs.plugin.list r
    assert_eq ab "$r"
}
