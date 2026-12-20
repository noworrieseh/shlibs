# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: log
# import: shlibs.plugin
# import: shlibs.stack

# lib/log names the caller from the emulated stack under the dash target (lib/log/_common.dash), so the rules
# for one function or library work in dash as they do in the other shells.  Only a wrapped library function has
# a frame: the stand-ins are called through __shlibs_api_call, as an alias made with the stack on would.
# (The other shells name the caller themselves; their tests are debug.test.sh's.)

setup() { SHLIBS_LOG=; SHLIBS_DEBUG=0; shlibs.stack.enable; }
teardown() { SHLIBS_LOG=; SHLIBS_DEBUG=0; }

__t_dash_only() { case $TEST_SHELL in dash) return 0 ;; esac; return 1; }

__t_log_caller() { log.debug "from a function"; }
__data_array_zz_t() { log.debug "array zz_t"; }
__data_array_zz_u() { log.debug "array zz_u"; }
__data_map_zz_t() { log.debug "map zz_t"; }
__data_array_zz_v() { log.info "array info"; log.debug "array debug"; }
__t_imports() { shlibs.import net.ip; }

test_caller_name() {
    __t_dash_only || return 0
    SHLIBS_LOG=debug
    run '__shlibs_api_call __t_log_caller'
    assert_contains "$ERR" "DEBUG __t_log_caller: from a function"
}

test_library_rule() {
    __t_dash_only || return 0
    SHLIBS_LOG="warn data.array=debug"
    run '__shlibs_api_call __data_array_zz_t; __shlibs_api_call __data_map_zz_t; __shlibs_api_call __t_log_caller'
    assert_contains "$ERR" "array zz_t"
    case $ERR in *"map zz_t"*|*"from a function"*) fail "rule leaked outside data.array: $ERR" ;; esac
}

test_function_rule_beats_library_rule() {
    __t_dash_only || return 0
    SHLIBS_LOG="data.array=off data.array.zz_t=debug"
    run '__shlibs_api_call __data_array_zz_t; __shlibs_api_call __data_array_zz_u'
    assert_contains "$ERR" "array zz_t"
    case $ERR in *"array zz_u"*) fail "data.array=off ignored: $ERR" ;; esac
}

test_rule_can_silence_and_order_does_not_matter() {
    __t_dash_only || return 0
    SHLIBS_LOG="data.array.zz_t=off debug"
    run '__shlibs_api_call __data_array_zz_t; __shlibs_api_call __data_array_zz_u'
    assert_contains "$ERR" "array zz_u"
    case $ERR in *"array zz_t"*) fail "data.array.zz_t=off ignored: $ERR" ;; esac
}

test_rules_per_logger() {
    __t_dash_only || return 0
    SHLIBS_LOG="warn data.array=info @f=file:$TEST_DIR/f.log off data.array=debug"
    run '__shlibs_api_call __data_array_zz_v'
    assert_contains "$ERR" "array info"
    case $ERR in *"array debug"*) fail "stderr took the file logger's rule" ;; esac
    assert_contains "$(cat "$TEST_DIR/f.log")" "array debug"
}

# a call from a function that is not wrapped is not given the name of an earlier call
test_caller_is_not_stale() {
    __t_dash_only || return 0
    SHLIBS_LOG="off data.array=debug"
    run '__shlibs_api_call __data_array_zz_t; __t_log_caller; __shlibs_api_call __data_array_zz_u'
    assert_contains "$ERR" "array zz_t"
    assert_contains "$ERR" "array zz_u"
    case $ERR in *"from a function"*) fail "a rule for data.array reached a function outside it: $ERR" ;; esac
}

test_library_rule_covers_its_init() {
    __t_dash_only || return 0
    SHLIBS_LOG="net.ip=debug"
    run 'shlibs.import net.ip'
    assert_contains "$ERR" "DEBUG net/ip/__init__: Entered"
}

# the loader's own lines are named for the loader's functions, as in bash, not for the module being loaded:
# a rule for net.ip does not show them
test_the_loaders_lines_are_not_the_modules() {
    __t_dash_only || return 0
    SHLIBS_LOG="off net.ip=debug"
    run 'shlibs.import net.ip'
    assert_contains "$ERR" "DEBUG net/ip/__init__: Entered"
    case $ERR in *"net/ip/__init__: Arg"*|*"net/ip/__init__: SOURCE"*) fail "the loader's line is named for the module: $ERR" ;; esac
}

# an import made inside a wrapped function: the file's top level is named for the file, not the function
test_an_init_is_named_for_its_file_even_inside_a_function() {
    __t_dash_only || return 0
    SHLIBS_LOG="net.ip=debug"
    run '__shlibs_api_call __t_imports'
    assert_contains "$ERR" "DEBUG net/ip/__init__: Entered"
    case $ERR in *"__t_imports:"*) fail "the file was named for the function: $ERR" ;; esac
}

test_without_the_stack_the_default_applies() {
    __t_dash_only || return 0
    shlibs.stack.disable
    SHLIBS_LOG="off data.array=debug"
    run '__shlibs_api_call __data_array_zz_t'
    assert_empty "$ERR"
}

test_the_stack_is_empty_after_the_calls() {
    __t_dash_only || return 0
    SHLIBS_LOG=debug
    run '__shlibs_api_call __t_log_caller'
    shlibs.stack.depth d
    assert_eq 0 "$d"
}
