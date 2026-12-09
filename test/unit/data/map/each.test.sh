# Copyright (c) 2026 Andrew Selkirk
# SPDX-License-Identifier: MIT
# import: data.map
# import: data.array

# Callbacks are called as: FUNC ARG... KEY VALUE (a body: $1 KEY, $2 VALUE)
# The order of a map's keys is not defined, so these tests never depend on it.
copyto() { data.map.set "$1" "$2" "$3"; }               # ARG=destination map KEY VALUE
count() { E_N=$((E_N + 1)); }
argc() { E_ARGC="$E_ARGC$# "; }
stop_first() { E_N=$((E_N + 1)); return 7; }
fail_first() { E_N=$((E_N + 1)); return 1; }
__tt_each_cb() { data.map.set "$1" "$2" "$3"; }       # reached as the public name tt.each.cb
inner() { E_N=$((E_N + 1)); }
outer() { data.map.each "$1" inner; }
undeclare_it() { E_N=$((E_N + 1)); data.map.undeclare "$1"; }
sum() { E_SUM=$((E_SUM + $2)); }                        # KEY VALUE (no ARG)
delete_others() {                                       # ARG=map KEY VALUE: delete every other key
    E_N=$((E_N + 1))
    for E_K in a b c; do [ "$E_K" = "$2" ] || data.map.delete "$1" "$E_K"; done
}
add_one() { E_N=$((E_N + 1)); data.map.set "$1" "new$E_N" x; }
compare() {                                             # ARG=map KEY VALUE: VALUE is the map's own
    data.map.get "$1" "$2" E_W
    [ "$3" = "$E_W" ] || E_BAD=$((E_BAD + 1))
    E_N=$((E_N + 1))
}

test_visits_every_pair_once() {
    data.map.global M; data.map.set M a 1 b 2 c 3
    data.map.global R
    E_N=0
    data.map.each M copyto R; rc=$?
    assert_eq 0 "$rc"
    data.map.get R a v; assert_eq 1 "$v"
    data.map.get R b v; assert_eq 2 "$v"
    data.map.get R c v; assert_eq 3 "$v"
    data.map.each M count
    assert_eq 3 "$E_N" "three keys, each once"
}

test_args_come_first() {
    data.map.global M; data.map.set M only 1
    E_ARGC=
    data.map.each M argc one two three
    assert_eq '5 ' "$E_ARGC" "three ARGs, the key and the value"
    E_ARGC=
    data.map.each M argc
    assert_eq '2 ' "$E_ARGC" "no ARG: just the key and the value"
}

test_empty_map_never_calls() {
    data.map.global E
    E_N=0
    data.map.each E count; rc=$?
    assert_eq 0 "$rc"
    assert_eq 0 "$E_N"
}

test_status_of_func_stops_the_loop() {
    data.map.global M; data.map.set M a 1 b 2 c 3
    E_N=0
    data.map.each M stop_first; rc=$?
    assert_eq 7 "$rc" "the status of FUNC"
    assert_eq 1 "$E_N" "the other keys are not visited"
}

test_status_1_of_func_is_returned_as_1() {
    data.map.global M; data.map.set M a 1 b 2
    E_N=0
    data.map.each M fail_first; rc=$?
    assert_eq 1 "$rc"
    assert_eq 1 "$E_N"
}

test_public_dotted_name() {
    data.map.global M; data.map.set M k v
    data.map.global R
    data.map.each M tt.each.cb R; rc=$?
    assert_eq 0 "$rc"
    data.map.get R k v; assert_eq v "$v"
}

# white space, command substitution, quotes, brackets, glob and zsh subscript characters, a leading
# dash, a tab and a newline in the keys, and the same kind of text in the values
test_hostile_keys_and_values_round_trip() {
    set -- 'sp ace' '$(touch pwned)' 'q"uo'"'"'te' 'br]acket' '*' '@' '-lead' '(i)x' 'tab	tab' 'new
line' '\n'
    E_COUNT=$#
    data.map.global M
    for key in "$@"; do data.map.set M "$key" "v:$key"; done
    E_N=0; E_BAD=0
    data.map.each M compare M
    assert_eq "$E_COUNT" "$E_N" "every key visited once"
    assert_eq 0 "$E_BAD" "every value is the map's own"
    if [ -e pwned ]; then fail "a key or value was executed"; fi
}

test_empty_value_is_passed() {
    data.map.global M; data.map.set M e ''
    data.map.global R
    data.map.each M copyto R
    data.map.has R e || fail "the key with an empty value was not visited"
    data.map.get R e v; assert_eq '' "$v"
}

test_awkward_args_arrive_whole() {
    data.map.global M; data.map.set M k v
    E_ARGC=
    data.map.each M argc 'two words' '' '*' '$(touch pwned)'
    assert_eq '6 ' "$E_ARGC" "four ARGs, the key and the value"
    if [ -e pwned ]; then fail "an ARG was executed"; fi
}

test_func_runs_in_the_current_shell() {
    data.map.global M; data.map.set M a 1 b 2 c 3
    E_SUM=0
    data.map.each M sum
    assert_eq 6 "$E_SUM"
}

# the native cursors keep their key list in a variable named after the cursor, so a nested walk must
# not share the outer one's cursor
test_nested_on_the_same_map() {
    data.map.global M; data.map.set M a 1 b 2 c 3
    E_N=0
    data.map.each M outer M
    assert_eq 9 "$E_N" "3 outer keys, each running a 3-key walk"
}

test_nested_on_two_maps() {
    data.map.global M; data.map.set M a 1 b 2
    data.map.global N; data.map.set N x 1 y 2 z 3
    E_N=0
    data.map.each M outer N
    assert_eq 6 "$E_N"
}

test_three_levels_deep() {
    data.map.global M; data.map.set M a 1 b 2
    E_N=0
    data.map.each M mid M
    assert_eq 8 "$E_N" "2 x 2 x 2"
}
mid() { data.map.each "$1" outer "$1"; }

# the walk is over the keys the map had at the start (see data.map.iter)
test_key_deleted_before_its_turn_is_skipped() {
    data.map.global M; data.map.set M a 1 b 2 c 3
    E_N=0
    data.map.each M delete_others M
    assert_eq 1 "$E_N" "the first key's call deleted the other two"
}

test_key_added_during_the_walk_is_not_visited() {
    data.map.global M; data.map.set M a 1 b 2
    E_N=0
    data.map.each M add_one M
    assert_eq 2 "$E_N"
    data.map.has M new1 || fail "the callback's own key was not added"
}

test_map_undeclared_during_the_walk_is_status_2() {
    data.map.global M; data.map.set M a 1 b 2 c 3
    E_N=0
    data.map.each M undeclare_it M; rc=$?
    assert_eq 2 "$rc"
    assert_eq 1 "$E_N" "stopped at the first key"
}

# the cursor, its key list and the depth counter are all gone when the call returns, however it ends
test_leaves_nothing_behind() {
    data.map.global M; data.map.set M a 1 b 2
    data.map.each M count
    assert_no_vars __data_map_each
    data.map.each M stop_first
    assert_no_vars __data_map_each
    data.map.each M outer M
    assert_no_vars __data_map_each
    data.map.each M undeclare_it M
    assert_no_vars __data_map_each
}

test_missing_func_is_status_2_and_calls_nothing() {
    data.map.global M; data.map.set M a 1
    assert_rc 2 'data.map.each M no_such_function_xyz'
    assert_rc 2 'data.map.each M no.such.function.xyz'
    assert_no_vars __data_map_each
}

test_a_command_is_a_func_too() {
    data.map.global M; data.map.set M a 1 b 2
    assert_rc 0 'data.map.each M true'
}

test_bad_arguments() {
    data.map.global M; data.map.set M a 1
    assert_rc 2 'data.map.each'
    assert_rc 2 'data.map.each M'
    assert_rc 2 'data.map.each nosuchmap count'           # unset
    assert_rc 2 "data.map.each 'bad name' count"
    for f in '' '.x' 'x.' 'a..b' '1f' 'f;ls' 'a b'; do assert_rc 2 "data.map.each M '$f'" "[$f]"; done
    E_SCALAR=hello
    assert_rc 2 'data.map.each E_SCALAR count'            # an ordinary variable is not a map
    data.array.global NOTMAP x
    assert_rc 2 'data.map.each NOTMAP count'              # nor is an array
    assert_no_vars __data_map_each
}

# ---- the body: a here-document run for each key ($1 KEY, $2 VALUE) ------------------------------------

count_in_the_caller() {                                 # state declared in the calling function
    local n=0
    data.map.each "$1" <<'EOF'
        n=$((n + 1))
EOF
    E_N=$n
}

test_body_visits_every_pair_once() {
    data.map.global M; data.map.set M a 1 b 2 c 3
    data.map.global R
    data.map.each M <<'EOF'
        data.map.set R "$1" "$2"
EOF
    rc=$?
    assert_eq 0 "$rc"
    data.map.get R a v; assert_eq 1 "$v"
    data.map.get R b v; assert_eq 2 "$v"
    data.map.get R c v; assert_eq 3 "$v"
    E_N=
    count_in_the_caller M
    assert_eq 3 "$E_N" "three keys, each once"
    if [ -n "${n+x}" ]; then fail "the caller's local n was left behind"; fi
}

test_body_hostile_keys_and_values_round_trip() {
    set -- 'sp ace' '$(touch pwned)' 'q"uo'"'"'te' 'br]acket' '*' '@' '-lead' '(i)x' 'tab	tab' 'new
line' '\n'
    E_COUNT=$#
    data.map.global M
    for key in "$@"; do data.map.set M "$key" "v:$key"; done
    E_N=0; E_BAD=0
    data.map.each M <<'EOF'
        compare M "$1" "$2"
EOF
    assert_eq "$E_COUNT" "$E_N" "every key visited once"
    assert_eq 0 "$E_BAD" "every value is the map's own"
    if [ -e pwned ]; then fail "a key or value was executed"; fi
}

test_body_status_stops_the_loop() {
    data.map.global M; data.map.set M a 1 b 2 c 3
    E_N=0
    data.map.each M <<'EOF'
        E_N=$((E_N + 1))
        [ "$E_N" -lt 2 ]
EOF
    rc=$?
    assert_eq 1 "$rc" "the status of the body's last command"
    assert_eq 2 "$E_N" "the third key is not visited"
    assert_no_vars __data_map_each
}

test_body_if_keeps_the_loop_going() {
    data.map.global M; data.map.set M a 1 b 2 c 3
    E_N=0
    data.map.each M <<'EOF'
        if [ "$2" = 2 ]; then E_N=$((E_N + 1)); fi
EOF
    rc=$?
    assert_eq 0 "$rc"
    assert_eq 1 "$E_N"
}

test_body_continue_break_and_return() {
    data.map.global M; data.map.set M a 1 b 2 c 3
    E_N=0
    data.map.each M <<'EOF'
        if [ "$1" = b ]; then continue; fi
        E_N=$((E_N + 1))
EOF
    rc=$?
    assert_eq 0 "$rc"
    assert_eq 2 "$E_N" "continue skips b"
    E_N=0
    data.map.each M <<'EOF'
        E_N=$((E_N + 1))
        break
EOF
    rc=$?
    assert_eq 0 "$rc" "break is status 0"
    assert_eq 1 "$E_N"
    assert_no_vars __data_map_each
    E_N=0
    data.map.each M <<'EOF'
        E_N=$((E_N + 1))
        return 7
EOF
    rc=$?
    assert_eq 7 "$rc" "return N is status N"
    assert_eq 1 "$E_N"
    assert_no_vars __data_map_each "the cursor a return leaves is freed"
}

test_body_nested_on_the_same_map() {
    data.map.global M; data.map.set M a 1 b 2 c 3
    E_N=0
    data.map.each M <<'EOF'
        data.map.each M <<'IN'
E_N=$((E_N + 1))
IN
EOF
    rc=$?
    assert_eq 0 "$rc"
    assert_eq 9 "$E_N" "3 outer keys, each running a 3-key walk"
    E_N=0
    data.map.each M <<'EOF'
        data.map.each M inner
EOF
    assert_eq 9 "$E_N" "a body running a FUNC walk"
    E_N=0
    data.map.each M <<'EOF'
        data.map.each M <<'IN'
E_N=$((E_N + 1))
return 5
IN
EOF
    rc=$?
    assert_eq 5 "$rc" "an inner return stops the outer walk too, through the body's status"
    assert_eq 1 "$E_N"
    assert_no_vars __data_map_each
}

test_body_map_undeclared_during_the_walk_is_status_2() {
    data.map.global M; data.map.set M a 1 b 2 c 3
    E_N=0
    data.map.each M <<'EOF'
        E_N=$((E_N + 1))
        data.map.undeclare M
EOF
    rc=$?
    assert_eq 2 "$rc"
    assert_eq 1 "$E_N"
    assert_no_vars __data_map_each
}

test_body_with_local_is_status_2_and_never_runs() {
    data.map.global M; data.map.set M a 1
    E_N=0
    data.map.each M <<'EOF'
        E_N=$((E_N + 1))
        local x=1
EOF
    rc=$?
    assert_eq 2 "$rc"
    assert_eq 0 "$E_N"
    assert_no_vars __data_map_each
}

test_body_that_does_not_parse_is_status_2_and_never_runs() {
    data.map.global M; data.map.set M a 1
    E_N=0
    data.map.each M <<'EOF'
        E_N=$((E_N + 1))
        if then fi (
EOF
    rc=$?
    assert_eq 2 "$rc"
    assert_eq 0 "$E_N"
    if type __data_heredoc_chk >/dev/null 2>&1; then fail "the check's function was left behind"; fi
}

test_body_bad_arguments() {
    data.map.global M; data.map.set M a 1
    assert_rc 2 'data.map.each M </dev/null' "no body"
    data.map.each M <<'EOF'
EOF
    rc=$?
    assert_eq 2 "$rc" "an empty here-document"
    data.map.each nosuchmap <<'EOF'
        :
EOF
    rc=$?
    assert_eq 2 "$rc" "not a map"
    data.array.global NOTMAP x
    data.map.each NOTMAP <<'EOF'
        :
EOF
    rc=$?
    assert_eq 2 "$rc" "an array is not a map"
    assert_no_vars __data_map_each
}

test_body_leaves_nothing_behind() {
    data.map.global M; data.map.set M a 1 b 2
    data.map.each M <<'EOF'
        :
EOF
    assert_no_vars __data_map_each
    assert_no_vars __dme_
    assert_no_vars __dml_
    assert_no_vars __dh_
}

# ---- performance ------------------------------------------------------------

# One call over 10 keys costs 1083 us in bash 5.3, 1569 in bash 3.2, 750 in zsh, 783 in dash (measured):
# 75 to 155 us a key, that of data.map.iter and next plus the call.  The budget is about 4 times the
# slowest, so a fork per key (about 750 us each) would fail it.
test_perf() {
    data.map.global P
    data.map.set P k1 v k2 v k3 v k4 v k5 v k6 v k7 v k8 v k9 v k10 v
    assert_perf 5000 50 'data.map.each P true' 'each of 10 keys'
}

perf_body() {                                           # 10 keys (test_perf_body)
    data.map.each P <<'EOF'
        :
EOF
}

# The body form adds one subshell a call (the syntax check, in data.heredoc --code;
# ksh93 does not fork for it) and an eval a key.  One call over 10 keys costs 1831 us in bash 5.3, 2428 in
# bash 3.2, 1475 in zsh, 1243 in dash and 628 in ksh93 (measured).  The budget is about 4 times the
# slowest.
test_perf_body() {
    data.map.global P
    data.map.set P k1 v k2 v k3 v k4 v k5 v k6 v k7 v k8 v k9 v k10 v
    assert_perf 10000 50 'perf_body' 'each body over 10 keys'
}
